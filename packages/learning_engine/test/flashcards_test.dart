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
  final t0 = DateTime.utc(2024, 1, 1);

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

  setUp(() {
    counter = 0;
    db = UserDatabase(NativeDatabase.memory());
    engine = DefaultLearningEngine(
      db: db,
      senses: _Senses({
        's1': sense('s1', 'financial institution', 0),
        's2': sense('s2', 'river side', 1),
      }),
      lexemes: _Lexemes({'lex1': lexeme}),
      srsAlgorithm: const Sm2Algorithm(),
      idGenerator: () => 'id${counter++}',
      clock: () => t0,
    );
  });

  tearDown(() => db.close());

  Future<Flashcard> card(String senseId) async {
    final item = (await engine.saveWordSense(StableId(senseId))).valueOrNull!;
    return (await engine.enableFlashcard(item.id)).valueOrNull!;
  }

  test('flashcard front/back come from the WordSense; enabling is idempotent',
      () async {
    final a = await card('s1');
    expect(a.front, 'bank');
    expect(a.back, 'financial institution');
    expect(a.state, const Sm2Algorithm().initial());
    final b = (await engine.enableFlashcard(a.savedItemId)).valueOrNull!;
    expect(b.id, a.id);
    expect(await db.select(db.flashcards).get(), hasLength(1));
  });

  test('enabling for an unknown item and fetching a missing card fail',
      () async {
    expect((await engine.enableFlashcard(StableId('x'))).errorOrNull,
        isA<NotFoundError>());
    expect((await engine.getFlashcard(StableId('x'))).errorOrNull,
        isA<NotFoundError>());
  });

  test('only flashcards due at or before now are returned', () async {
    final a = await card('s1');
    final b = await card('s2');
    // Both cards are due at creation time t0.
    expect(await engine.getDueFlashcards(t0.subtract(const Duration(seconds: 1))),
        isEmpty);
    expect((await engine.getDueFlashcards(t0)).map((c) => c.id),
        containsAll([a.id, b.id]));

    final review = await engine.submitReview(a.id, ReviewRating.good, t0);
    final next = review.valueOrNull!.flashcard.nextReviewTime;
    final dueAtT0 = await engine.getDueFlashcards(t0);
    expect(dueAtT0.map((c) => c.id), [b.id]);
    // Boundary: due exactly at its next review time.
    final dueAtNext = await engine.getDueFlashcards(next);
    expect(dueAtNext.map((c) => c.id), containsAll([a.id, b.id]));
  });

  test('startReviewSession persists state started and returns due cards',
      () async {
    final a = await card('s1');
    final session = await engine.startReviewSession(t0);
    expect(session.state, ReviewSessionState.started);
    expect(session.dueCards.map((c) => c.id), [a.id]);
    final rows = await db.select(db.reviewSessions).get();
    expect(rows, hasLength(1));
    expect(rows.single.state, 'started');
    expect(rows.single.id, session.id.value);
    expect((await engine.getReviewSessionState(session.id)).valueOrNull,
        ReviewSessionState.started);
    expect((await engine.getReviewSessionState(StableId('x'))).errorOrNull,
        isA<NotFoundError>());
  });

  test('submitReview stores state, next review time, and a history row',
      () async {
    final a = await card('s1');
    final later = t0.add(const Duration(days: 1));
    final out = (await engine.submitReview(a.id, ReviewRating.good, later))
        .valueOrNull!;
    final expected =
        const Sm2Algorithm().schedule(a.state, ReviewRating.good, later);
    expect(out.flashcard.state, expected);
    expect(out.flashcard.nextReviewTime.isAtSameMomentAs(expected.nextReviewAt!),
        isTrue);

    final stored = (await engine.getFlashcard(a.savedItemId)).valueOrNull!;
    expect(stored.state, expected);

    final history = await db.select(db.reviewHistory).get();
    expect(history, hasLength(1));
    expect(history.single.id, out.reviewHistoryId.value);
    expect(history.single.flashcardId, a.id.value);
    expect(history.single.rating, 4);
    expect(history.single.reviewedAt.isAtSameMomentAs(later), isTrue);
    expect(history.single.previousNextReviewTime.isAtSameMomentAs(t0), isTrue);
    expect(
        history.single.newNextReviewTime.isAtSameMomentAs(expected.nextReviewAt!),
        isTrue);

    await engine.submitReview(a.id, ReviewRating.easy, later);
    expect(await db.select(db.reviewHistory).get(), hasLength(2));
  });

  test('submitReview for an unknown flashcard fails without writing',
      () async {
    final r = await engine.submitReview(
        StableId('nope'), ReviewRating.good, t0);
    expect(r.errorOrNull, isA<NotFoundError>());
    expect(await db.select(db.reviewHistory).get(), isEmpty);
  });

  test('corrupt stored state returns a ValidationError and no history',
      () async {
    final a = await card('s1');
    await db.customStatement(
        "UPDATE flashcards SET algorithm_state_json = 'not json'");
    final r = await engine.submitReview(a.id, ReviewRating.good, t0);
    expect(r.errorOrNull, isA<ValidationError>());
    expect(await db.select(db.reviewHistory).get(), isEmpty);
  });
}
