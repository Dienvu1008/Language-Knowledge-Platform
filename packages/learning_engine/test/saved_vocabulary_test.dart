import 'package:drift/native.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:test/test.dart';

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
  late UserDatabase db;
  late DefaultLearningEngine engine;
  var counter = 0;
  var tick = 0;

  final src = StableId('src');
  final en = LanguageCode('en');
  final lexeme = Lexeme(
      id: StableId('lex1'),
      lemma: 'bank',
      languageCode: en,
      partOfSpeech: 'noun',
      sourceRecordId: src);
  WordSense sense(String id, String def, int order) => WordSense(
      id: StableId(id),
      lexemeId: lexeme.id,
      definitionText: def,
      definitionLanguageCode: en,
      senseOrder: order,
      sourceRecordId: src);

  late Map<String, WordSense> senseMap;

  setUp(() {
    counter = 0;
    tick = 0;
    senseMap = {
      's1': sense('s1', 'financial institution', 0),
      's2': sense('s2', 'river side', 1),
    };
    db = UserDatabase(NativeDatabase.memory());
    engine = DefaultLearningEngine(
      db: db,
      senses: _Senses(senseMap),
      lexemes: _Lexemes({'lex1': lexeme}),
      srsAlgorithm: const Sm2Algorithm(),
      idGenerator: () => 'id${counter++}',
      clock: () => DateTime.utc(2024, 1, 1).add(Duration(seconds: tick++)),
    );
  });

  tearDown(() => db.close());

  Future<SavedVocabularyItem> save(String id) async =>
      (await engine.saveWordSense(StableId(id))).valueOrNull!;

  test('save snapshots headword and definition from core repositories',
      () async {
    final item = await save('s1');
    expect(item.headwordSnapshot, 'bank');
    expect(item.definitionSnapshot, 'financial institution');
    expect(item.wordSenseId, StableId('s1'));
  });

  test('snapshot is unchanged after the source definition changes', () async {
    await save('s1');
    senseMap['s1'] = sense('s1', 'changed', 0);
    final again = await save('s1');
    expect(again.definitionSnapshot, 'financial institution');
  });

  test('saving twice keeps one item; two senses save independently',
      () async {
    final a = await save('s1');
    final b = await save('s1');
    await save('s2');
    expect(b.id, a.id);
    expect(await engine.listSavedItems(), hasLength(2));
  });

  test('saving an unknown sense returns NotFoundError', () async {
    final r = await engine.saveWordSense(StableId('nope'));
    expect(r.errorOrNull, isA<NotFoundError>());
    expect(await engine.listSavedItems(), isEmpty);
  });

  test('collections: create, rename, validate, membership is idempotent',
      () async {
    final item = await save('s1');
    final c = (await engine.createCollection('  Travel ')).valueOrNull!;
    expect(c.name, 'Travel');
    expect((await engine.createCollection('  ')).errorOrNull,
        isA<ValidationError>());
    final renamed = (await engine.renameCollection(c.id, 'Trips')).valueOrNull!;
    expect(renamed.name, 'Trips');
    expect((await engine.renameCollection(StableId('x'), 'a')).errorOrNull,
        isA<NotFoundError>());

    await engine.addToCollection(item.id, c.id);
    await engine.addToCollection(item.id, c.id);
    final items = (await engine.getCollectionItems(c.id)).valueOrNull!;
    expect(items.map((i) => i.id), [item.id]);
  });

  test('an item can belong to zero or many collections', () async {
    final item = await save('s1');
    final c1 = (await engine.createCollection('a')).valueOrNull!;
    final c2 = (await engine.createCollection('b')).valueOrNull!;
    expect((await engine.getCollectionsOfItem(item.id)).valueOrNull, isEmpty);
    await engine.addToCollection(item.id, c1.id);
    await engine.addToCollection(item.id, c2.id);
    expect((await engine.getCollectionsOfItem(item.id)).valueOrNull,
        hasLength(2));
  });

  test('deleting a collection keeps its items', () async {
    final item = await save('s1');
    final c = (await engine.createCollection('a')).valueOrNull!;
    await engine.addToCollection(item.id, c.id);
    expect((await engine.deleteCollection(c.id)).isSuccess, isTrue);
    expect(await engine.listCollections(), isEmpty);
    expect(await engine.listSavedItems(), hasLength(1));
    expect((await engine.getCollectionsOfItem(item.id)).valueOrNull, isEmpty);
    expect((await engine.deleteCollection(c.id)).errorOrNull,
        isA<NotFoundError>());
  });

  test('tags are trimmed, de-duplicated, sorted, and removable', () async {
    final item = await save('s1');
    await engine.addTag(item.id, ' verb ');
    await engine.addTag(item.id, 'verb');
    await engine.addTag(item.id, 'a1');
    expect((await engine.addTag(item.id, ' ')).errorOrNull,
        isA<ValidationError>());
    var got = (await engine.getSavedItem(item.id)).valueOrNull!;
    expect(got.tags, ['a1', 'verb']);
    await engine.removeTag(item.id, 'a1');
    got = (await engine.getSavedItem(item.id)).valueOrNull!;
    expect(got.tags, ['verb']);
  });

  test('note can be set, replaced, and cleared', () async {
    final item = await save('s1');
    await engine.setNote(item.id, 'first');
    await engine.setNote(item.id, 'second');
    expect((await engine.getSavedItem(item.id)).valueOrNull!.note, 'second');
    await engine.setNote(item.id, '  ');
    expect((await engine.getSavedItem(item.id)).valueOrNull!.note, isNull);
  });

  test('remove cascades memberships, tags, note, and hard-deletes flashcard',
      () async {
    final item = await save('s1');
    final keep = await save('s2');
    final c = (await engine.createCollection('a')).valueOrNull!;
    await engine.addToCollection(item.id, c.id);
    await engine.addToCollection(keep.id, c.id);
    await engine.addTag(item.id, 't');
    await engine.setNote(item.id, 'n');
    final now = DateTime.utc(2024, 2, 1);
    await db.into(db.flashcards).insert(FlashcardsCompanion.insert(
        id: 'fc1',
        savedItemId: item.id.value,
        front: 'f',
        back: 'b',
        algorithmStateJson: '{}',
        nextReviewTime: now,
        lastModified: now));
    await db.into(db.reviewHistory).insert(ReviewHistoryCompanion.insert(
        id: 'rh1',
        flashcardId: 'fc1',
        rating: 4,
        reviewedAt: now,
        previousNextReviewTime: now,
        newNextReviewTime: now,
        lastModified: now));

    expect((await engine.removeSavedItem(item.id)).isSuccess, isTrue);

    expect((await engine.getSavedItem(item.id)).errorOrNull,
        isA<NotFoundError>());
    expect(await db.select(db.collectionMemberships).get(), hasLength(1));
    expect(await db.select(db.tags).get(), isEmpty);
    expect(await db.select(db.notes).get(), isEmpty);
    expect(await db.select(db.flashcards).get(), isEmpty);
    expect(await db.select(db.reviewHistory).get(), isEmpty);
    expect(await engine.listSavedItems(), hasLength(1));
    expect((await engine.removeSavedItem(item.id)).errorOrNull,
        isA<NotFoundError>());
  });
}
