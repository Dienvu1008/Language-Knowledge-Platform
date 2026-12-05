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
  const sm2 = Sm2Algorithm();
  final t0 = DateTime.utc(2025, 1, 1, 8);

  // Requirement 18.1: SM-2 worked examples beyond sm2_algorithm_test.
  group('SM-2 worked examples', () {
    test('first review ratings: ease delta and 1-day interval', () {
      // q=5 +0.10, q=4 0.00, q=3 -0.14 (pass); q=2 -0.32 (fail).
      final expectedEase = {
        ReviewRating.easy: 2.6,
        ReviewRating.good: 2.5,
        ReviewRating.hard: 2.36,
        ReviewRating.almost: 2.18,
      };
      expectedEase.forEach((rating, ease) {
        final s = sm2.schedule(sm2.initial(), rating, t0);
        expect(s.easeFactor, closeTo(ease, 1e-9), reason: '$rating');
        expect(s.intervalDays, 1, reason: '$rating');
        expect(s.repetitions, rating.isPass ? 1 : 0, reason: '$rating');
      });
    });

    test('four consecutive "good" reviews: 1, 6, 15, 38 days', () {
      var s = sm2.initial();
      final intervals = <int>[];
      for (var i = 0; i < 4; i++) {
        s = sm2.schedule(s, ReviewRating.good, t0);
        intervals.add(s.intervalDays);
      }
      expect(intervals, [1, 6, 15, 38]);
      expect(s.easeFactor, closeTo(2.5, 1e-9));
      expect(s.repetitions, 4);
      expect(s.nextReviewAt, t0.add(const Duration(days: 38)));
    });

    test('fail after passes, then recovery restarts at 1 then 6 days', () {
      var s = sm2.schedule(sm2.initial(), ReviewRating.easy, t0); // 2.6
      s = sm2.schedule(s, ReviewRating.easy, t0); // 2.7
      s = sm2.schedule(s, ReviewRating.blackout, t0);
      expect(s.repetitions, 0);
      expect(s.intervalDays, 1);
      expect(s.easeFactor, closeTo(1.9, 1e-9)); // 2.7 - 0.8
      s = sm2.schedule(s, ReviewRating.good, t0);
      expect(s.repetitions, 1);
      expect(s.intervalDays, 1);
      s = sm2.schedule(s, ReviewRating.good, t0);
      expect(s.repetitions, 2);
      expect(s.intervalDays, 6);
      expect(s.easeFactor, closeTo(1.9, 1e-9));
    });

    test('schedule does not mutate the previous state', () {
      final before = sm2.initial();
      sm2.schedule(before, ReviewRating.easy, t0);
      expect(before, sm2.initial());
    });
  });

  group('learning engine', () {
    late UserDatabase db;
    late DefaultLearningEngine engine;
    late Map<String, WordSense> senseMap;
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

    // Requirement 13.2: two consecutive reviews through the engine.
    test('consecutive reviews through the engine advance the schedule',
        () async {
      final item = await save('s1');
      final card = (await engine.enableFlashcard(item.id)).valueOrNull!;
      final r1 = (await engine.submitReview(card.id, ReviewRating.good, t0))
          .valueOrNull!;
      expect(r1.flashcard.state.intervalDays, 1);
      final t1 = t0.add(const Duration(days: 1));
      final r2 = (await engine.submitReview(card.id, ReviewRating.good, t1))
          .valueOrNull!;
      expect(r2.flashcard.state.repetitions, 2);
      expect(r2.flashcard.state.intervalDays, 6);
      expect(r2.flashcard.nextReviewTime.isAtSameMomentAs(
          t1.add(const Duration(days: 6))), isTrue);
      expect(await db.select(db.reviewHistory).get(), hasLength(2));
    });

    // Requirement 13.9: review session state.
    test('session with no due cards is started and empty', () async {
      final session = await engine.startReviewSession(t0);
      expect(session.state, ReviewSessionState.started);
      expect(session.dueCards, isEmpty);
    });

    test('each session gets its own id and persisted state', () async {
      final a = await engine.startReviewSession(t0);
      final b = await engine.startReviewSession(t0);
      expect(a.id, isNot(b.id));
      expect(await db.select(db.reviewSessions).get(), hasLength(2));
      expect((await engine.getReviewSessionState(b.id)).valueOrNull,
          ReviewSessionState.started);
    });

    test('submitting a review does not change the started session state',
        () async {
      final item = await save('s1');
      final card = (await engine.enableFlashcard(item.id)).valueOrNull!;
      final session = await engine.startReviewSession(t0);
      expect(session.dueCards.map((c) => c.id), [card.id]);
      await engine.submitReview(card.id, ReviewRating.easy, t0);
      expect((await engine.getReviewSessionState(session.id)).valueOrNull,
          ReviewSessionState.started);
    });

    // Requirement 12.7: tags and notes.
    test('tags and note are independent and survive each other', () async {
      final item = await save('s1');
      await engine.addTag(item.id, 'b');
      await engine.setNote(item.id, 'remember');
      await engine.addTag(item.id, 'a');
      final got = (await engine.getSavedItem(item.id)).valueOrNull!;
      expect(got.tags, ['a', 'b']);
      expect(got.note, 'remember');
    });

    test('tags and notes on an unknown item return NotFoundError', () async {
      final missing = StableId('missing');
      expect((await engine.addTag(missing, 't')).errorOrNull,
          isA<NotFoundError>());
      expect((await engine.setNote(missing, 'n')).errorOrNull,
          isA<NotFoundError>());
    });

    test('removing an absent tag leaves tags unchanged', () async {
      final item = await save('s1');
      await engine.addTag(item.id, 'x');
      await engine.removeTag(item.id, 'y');
      expect((await engine.getSavedItem(item.id)).valueOrNull!.tags, ['x']);
    });

    // Requirement 12.8: snapshot on create.
    test('new item has snapshot, creation time, and no tags or note',
        () async {
      final item = await save('s2');
      expect(item.headwordSnapshot, 'bank');
      expect(item.definitionSnapshot, 'river side');
      expect(item.isOrphaned, isFalse);
      expect(item.tags, isEmpty);
      expect(item.note, isNull);
      expect(item.createdAt.isUtc || item.createdAt.year == 2024, isTrue);
    });

    test('persisted snapshot survives removal of the source sense', () async {
      final item = await save('s1');
      senseMap.remove('s1');
      final got = (await engine.getSavedItem(item.id)).valueOrNull!;
      expect(got.headwordSnapshot, 'bank');
      expect(got.definitionSnapshot, 'financial institution');
    });
  });
}
