import 'package:drift/native.dart';
import 'package:glados/glados.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

class _Senses implements WordSenseRepository {
  _Senses(this.items);
  final Map<String, WordSense> items;
  @override
  Future<WordSense?> getById(StableId id) async => items[id.value];
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async =>
      items.values.where((s) => s.lexemeId == lexemeId).toList();
}

class _Lexemes implements LexemeRepository {
  _Lexemes(this.items);
  final Map<String, Lexeme> items;
  @override
  Future<Lexeme?> getById(StableId id) async => items[id.value];
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

void main() {
  final src = StableId('src');
  final en = LanguageCode('en');
  final lexeme = Lexeme(
      id: StableId('lex1'),
      lemma: 'bank',
      languageCode: en,
      partOfSpeech: 'noun',
      sourceRecordId: src);
  WordSense sense(String id, int order) => WordSense(
      id: StableId(id),
      lexemeId: lexeme.id,
      definitionText: 'def $id',
      definitionLanguageCode: en,
      senseOrder: order,
      sourceRecordId: src);

  // Feature: language-knowledge-platform, Property 36: Removing a saved item cascades completely and permanently
  // **Validates: Requirements 12.9, 12.13**
  Glados3<int, int, int>(
    any.intInRange(1, 5), // collections the target belongs to
    any.intInRange(1, 5), // tags on the target
    any.intInRange(0, 3), // reviews submitted for the target's flashcard
    ExploreConfig(numRuns: 100),
  ).test('removing a saved item cascades completely and permanently',
      (nCollections, nTags, nReviews) async {
    final db = UserDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var counter = 0;
    var tick = 0;
    final engine = DefaultLearningEngine(
      db: db,
      senses: _Senses({'s1': sense('s1', 0), 's2': sense('s2', 1)}),
      lexemes: _Lexemes({'lex1': lexeme}),
      srsAlgorithm: const Sm2Algorithm(),
      idGenerator: () => 'id${counter++}',
      clock: () => DateTime.utc(2024, 1, 1).add(Duration(seconds: tick++)),
    );

    final target = (await engine.saveWordSense(StableId('s1'))).valueOrNull!;
    final other = (await engine.saveWordSense(StableId('s2'))).valueOrNull!;

    for (var i = 0; i < nCollections; i++) {
      final c = (await engine.createCollection('c$i')).valueOrNull!;
      await engine.addToCollection(target.id, c.id);
      await engine.addToCollection(other.id, c.id);
    }
    for (var i = 0; i < nTags; i++) {
      await engine.addTag(target.id, 't$i');
    }
    await engine.setNote(target.id, 'note');
    await engine.addTag(other.id, 'keep');
    await engine.setNote(other.id, 'keep note');

    final card = (await engine.enableFlashcard(target.id)).valueOrNull!;
    final otherCard = (await engine.enableFlashcard(other.id)).valueOrNull!;
    final t0 = DateTime.utc(2024, 3, 1);
    for (var i = 0; i < nReviews; i++) {
      await engine.submitReview(card.id, ReviewRating.good, t0);
    }
    await engine.submitReview(otherCard.id, ReviewRating.good, t0);

    expect((await engine.removeSavedItem(target.id)).isSuccess, isTrue);

    // Item itself is gone.
    expect((await engine.getSavedItem(target.id)).errorOrNull,
        isA<NotFoundError>());
    expect((await engine.listSavedItems()).map((i) => i.id), [other.id]);

    // No residue anywhere in the database (permanent, no archived copy).
    final memberships = await db.select(db.collectionMemberships).get();
    expect(memberships, hasLength(nCollections));
    expect(memberships.map((m) => m.savedItemId).toSet(), {other.id.value});
    final tags = await db.select(db.tags).get();
    expect(tags.map((t) => t.savedItemId).toSet(), {other.id.value});
    expect(tags, hasLength(1));
    final notes = await db.select(db.notes).get();
    expect(notes.map((n) => n.savedItemId).toList(), [other.id.value]);
    final cards = await db.select(db.flashcards).get();
    expect(cards.map((c) => c.id).toList(), [otherCard.id.value]);
    final history = await db.select(db.reviewHistory).get();
    expect(history.map((h) => h.flashcardId).toSet(), {otherCard.id.value});
    expect((await engine.getFlashcard(target.id)).errorOrNull,
        isA<NotFoundError>());
  });
}
