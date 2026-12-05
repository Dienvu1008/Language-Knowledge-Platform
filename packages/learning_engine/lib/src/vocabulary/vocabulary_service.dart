import 'dart:math';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

import 'vocabulary_models.dart';

/// Generates unique record ids.
typedef IdGenerator = String Function();

final Random _random = Random.secure();

/// Default [IdGenerator]: 128 random bits as lowercase hex.
String randomRecordId() => List.generate(
      16,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();

/// Saved vocabulary, collections, tags, and notes over the User_Database.
///
/// Reads headword and definition only through the injected `lexicon_core`
/// repositories, never Knowledge_Database tables (Requirement 12.12).
/// Subclasses (the full learning engine) extend this class.
class VocabularyService {
  VocabularyService({
    required this.db,
    required this.senses,
    required this.lexemes,
    DateTime Function()? clock,
    IdGenerator? idGenerator,
  })  : clock = clock ?? DateTime.now,
        newId = idGenerator ?? randomRecordId;

  final UserDatabase db;
  final WordSenseRepository senses;
  final LexemeRepository lexemes;
  final DateTime Function() clock;
  final IdGenerator newId;

  Future<Result<SavedVocabularyItem, LkpError>> saveWordSense(
      StableId wordSenseId) async {
    final existing = await (db.select(db.savedVocabularyItems)
          ..where((t) => t.wordSenseStableId.equals(wordSenseId.value)))
        .getSingleOrNull();
    if (existing != null) return Result.success(await _load(existing.id));

    final sense = await senses.getById(wordSenseId);
    if (sense == null) return const Result.failure(NotFoundError('Word sense not found.'));
    final lexeme = await lexemes.getById(sense.lexemeId);
    if (lexeme == null) return const Result.failure(NotFoundError('Lexeme not found.'));

    final now = clock();
    final id = newId();
    // Check again inside the transaction so concurrent saves stay single.
    final savedId = await db.transaction(() async {
      final again = await (db.select(db.savedVocabularyItems)
            ..where((t) => t.wordSenseStableId.equals(wordSenseId.value)))
          .getSingleOrNull();
      if (again != null) return again.id;
      await db.into(db.savedVocabularyItems).insert(
            SavedVocabularyItemsCompanion.insert(
              id: id,
              wordSenseStableId: wordSenseId.value,
              headwordSnapshot: lexeme.lemma,
              definitionSnapshot: sense.definitionText,
              createdAt: now,
              lastModified: now,
            ),
          );
      return id;
    });
    return Result.success(await _load(savedId));
  }

  Future<Result<SavedVocabularyItem, LkpError>> getSavedItem(
      StableId savedItemId) async {
    if (!await _itemExists(savedItemId)) return _itemNotFound();
    return Result.success(await _load(savedItemId.value));
  }

  Future<List<SavedVocabularyItem>> listSavedItems() async {
    final rows = await (db.select(db.savedVocabularyItems)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    return [for (final r in rows) await _load(r.id)];
  }

  Future<Result<void, LkpError>> removeSavedItem(StableId savedItemId) async {
    if (!await _itemExists(savedItemId)) return _itemNotFound();
    final id = savedItemId.value;
    await db.transaction(() async {
      await (db.delete(db.collectionMemberships)
            ..where((t) => t.savedItemId.equals(id)))
          .go();
      await (db.delete(db.tags)..where((t) => t.savedItemId.equals(id))).go();
      await (db.delete(db.notes)..where((t) => t.savedItemId.equals(id))).go();
      // Hard delete: the flashcard and its review history are removed, not
      // archived (Requirement 12.13). History rows reference the flashcard.
      final cards = await (db.select(db.flashcards)
            ..where((t) => t.savedItemId.equals(id)))
          .get();
      for (final card in cards) {
        await (db.delete(db.reviewHistory)
              ..where((t) => t.flashcardId.equals(card.id)))
            .go();
      }
      await (db.delete(db.flashcards)..where((t) => t.savedItemId.equals(id)))
          .go();
      await (db.delete(db.savedVocabularyItems)..where((t) => t.id.equals(id)))
          .go();
    });
    return const Result.success(null);
  }

  // Collections

  Future<Result<Collection, LkpError>> createCollection(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return _emptyName();
    final now = clock();
    final id = newId();
    await db.into(db.collections).insert(CollectionsCompanion.insert(
        id: id, name: clean, createdAt: now, lastModified: now));
    return Result.success(
        Collection(id: StableId(id), name: clean, createdAt: now));
  }

  Future<Result<Collection, LkpError>> renameCollection(
      StableId collectionId, String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return _emptyName();
    final updated = await (db.update(db.collections)
          ..where((t) => t.id.equals(collectionId.value)))
        .write(CollectionsCompanion(
            name: Value(clean), lastModified: Value(clock())));
    if (updated == 0) return _collectionNotFound();
    final row = await (db.select(db.collections)
          ..where((t) => t.id.equals(collectionId.value)))
        .getSingle();
    return Result.success(_collection(row));
  }

  Future<Result<void, LkpError>> deleteCollection(StableId collectionId) async {
    final id = collectionId.value;
    final deleted = await db.transaction(() async {
      await (db.delete(db.collectionMemberships)
            ..where((t) => t.collectionId.equals(id)))
          .go();
      return (db.delete(db.collections)..where((t) => t.id.equals(id))).go();
    });
    if (deleted == 0) return _collectionNotFound();
    return const Result.success(null);
  }

  Future<List<Collection>> listCollections() async {
    final rows = await (db.select(db.collections)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    return [for (final r in rows) _collection(r)];
  }

  Future<Result<void, LkpError>> addToCollection(
      StableId savedItemId, StableId collectionId) async {
    if (!await _itemExists(savedItemId)) return _itemNotFound();
    if (!await _collectionExists(collectionId)) return _collectionNotFound();
    final exists = await (db.select(db.collectionMemberships)
          ..where((t) =>
              t.savedItemId.equals(savedItemId.value) &
              t.collectionId.equals(collectionId.value)))
        .getSingleOrNull();
    if (exists == null) {
      await db.into(db.collectionMemberships).insert(
          CollectionMembershipsCompanion.insert(
              id: newId(),
              savedItemId: savedItemId.value,
              collectionId: collectionId.value,
              lastModified: clock()));
    }
    return const Result.success(null);
  }

  Future<Result<void, LkpError>> removeFromCollection(
      StableId savedItemId, StableId collectionId) async {
    await (db.delete(db.collectionMemberships)
          ..where((t) =>
              t.savedItemId.equals(savedItemId.value) &
              t.collectionId.equals(collectionId.value)))
        .go();
    return const Result.success(null);
  }

  Future<Result<List<SavedVocabularyItem>, LkpError>> getCollectionItems(
      StableId collectionId) async {
    if (!await _collectionExists(collectionId)) return _collectionNotFound();
    final ids = (await (db.select(db.collectionMemberships)
              ..where((t) => t.collectionId.equals(collectionId.value)))
            .get())
        .map((m) => m.savedItemId)
        .toSet();
    final all = await listSavedItems();
    return Result.success(
        [for (final i in all) if (ids.contains(i.id.value)) i]);
  }

  Future<Result<List<Collection>, LkpError>> getCollectionsOfItem(
      StableId savedItemId) async {
    if (!await _itemExists(savedItemId)) return _itemNotFound();
    final ids = (await (db.select(db.collectionMemberships)
              ..where((t) => t.savedItemId.equals(savedItemId.value)))
            .get())
        .map((m) => m.collectionId)
        .toSet();
    final all = await listCollections();
    return Result.success(
        [for (final c in all) if (ids.contains(c.id.value)) c]);
  }

  // Tags and note

  Future<Result<void, LkpError>> addTag(
      StableId savedItemId, String tag) async {
    final clean = tag.trim();
    if (clean.isEmpty) {
      return const Result.failure(
          ValidationError('Tag must not be empty.', field: 'tag'));
    }
    if (!await _itemExists(savedItemId)) return _itemNotFound();
    final exists = await (db.select(db.tags)
          ..where((t) =>
              t.savedItemId.equals(savedItemId.value) &
              t.tagText.equals(clean)))
        .getSingleOrNull();
    if (exists == null) {
      await db.into(db.tags).insert(TagsCompanion.insert(
          id: newId(),
          savedItemId: savedItemId.value,
          tagText: clean,
          lastModified: clock()));
    }
    return const Result.success(null);
  }

  Future<Result<void, LkpError>> removeTag(
      StableId savedItemId, String tag) async {
    await (db.delete(db.tags)
          ..where((t) =>
              t.savedItemId.equals(savedItemId.value) &
              t.tagText.equals(tag.trim())))
        .go();
    return const Result.success(null);
  }

  Future<Result<void, LkpError>> setNote(
      StableId savedItemId, String text) async {
    if (!await _itemExists(savedItemId)) return _itemNotFound();
    final id = savedItemId.value;
    await db.transaction(() async {
      await (db.delete(db.notes)..where((t) => t.savedItemId.equals(id))).go();
      if (text.trim().isNotEmpty) {
        await db.into(db.notes).insert(NotesCompanion.insert(
            id: newId(),
            savedItemId: id,
            noteText: text,
            lastModified: clock()));
      }
    });
    return const Result.success(null);
  }

  // Helpers

  Future<bool> _itemExists(StableId id) async =>
      await (db.select(db.savedVocabularyItems)
            ..where((t) => t.id.equals(id.value)))
          .getSingleOrNull() !=
      null;

  Future<bool> _collectionExists(StableId id) async =>
      await (db.select(db.collections)..where((t) => t.id.equals(id.value)))
          .getSingleOrNull() !=
      null;

  Future<SavedVocabularyItem> _load(String id) async {
    final row = await (db.select(db.savedVocabularyItems)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    final tagRows = await (db.select(db.tags)
          ..where((t) => t.savedItemId.equals(id)))
        .get();
    final note = await (db.select(db.notes)
          ..where((t) => t.savedItemId.equals(id)))
        .getSingleOrNull();
    return SavedVocabularyItem(
      id: StableId(row.id),
      wordSenseId: StableId(row.wordSenseStableId),
      headwordSnapshot: row.headwordSnapshot,
      definitionSnapshot: row.definitionSnapshot,
      isOrphaned: row.isOrphaned,
      createdAt: row.createdAt,
      tags: ([for (final t in tagRows) t.tagText]..sort()),
      note: note?.noteText,
    );
  }

  Collection _collection(dynamic row) => Collection(
      id: StableId(row.id as String),
      name: row.name as String,
      createdAt: row.createdAt as DateTime);

  Result<T, LkpError> _itemNotFound<T>() =>
      Result.failure(const NotFoundError('Saved item not found.'));

  Result<T, LkpError> _collectionNotFound<T>() =>
      Result.failure(const NotFoundError('Collection not found.'));

  Result<T, LkpError> _emptyName<T>() => Result.failure(
      const ValidationError('Name must not be empty.', field: 'name'));
}
