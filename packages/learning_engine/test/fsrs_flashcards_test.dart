import 'dart:convert';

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
  final t0 = DateTime.utc(2024, 1, 1, 9);
  final src = StableId('src');
  final en = LanguageCode('en');
  final lexeme = Lexeme(
      id: StableId('lex1'),
      lemma: 'bank',
      languageCode: en,
      partOfSpeech: 'noun',
      sourceRecordId: src);
  final senses = {
    for (var i = 0; i < 4; i++)
      's$i': WordSense(
          id: StableId('s$i'),
          lexemeId: lexeme.id,
          definitionText: 'definition $i',
          definitionLanguageCode: en,
          senseOrder: i,
          sourceRecordId: src),
  };

  DefaultLearningEngine engineOn(UserDatabase db, SrsAlgorithm srs,
      {String idPrefix = 'id'}) {
    var counter = 0;
    return DefaultLearningEngine(
      db: db,
      senses: _Senses(senses),
      lexemes: _Lexemes({'lex1': lexeme}),
      srsAlgorithm: srs,
      idGenerator: () => '$idPrefix${counter++}',
      clock: () => t0,
    );
  }

  SrsDispatcher fsrsDefault() => SrsDispatcher(
      defaultAlgorithm: FsrsAlgorithm(), others: const [Sm2Algorithm()]);

  Future<Flashcard> card(DefaultLearningEngine e, String senseId) async {
    final item = (await e.saveWordSense(StableId(senseId))).valueOrNull!;
    return (await e.enableFlashcard(item.id)).valueOrNull!;
  }

  Future<String> stateJson(UserDatabase db, StableId id) async =>
      (await (db.select(db.flashcards)..where((t) => t.id.equals(id.value)))
              .getSingle())
          .algorithmStateJson;

  test('mixed deck: SM-2 cards stay on SM-2, new cards are FSRS', () async {
    final db = UserDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    // Two cards created and reviewed under SM-2 ...
    final sm2Engine = engineOn(db, const Sm2Algorithm());
    final a = await card(sm2Engine, 's0');
    await sm2Engine.submitReview(a.id, ReviewRating.good, t0);
    // ... then the app switches to FSRS (same database, new engine).
    final mixed = engineOn(db, fsrsDefault(), idPrefix: 'second');
    final b = await card(mixed, 's1');
    expect(b.state.algorithm, FsrsAlgorithm.id);

    final later = t0.add(const Duration(days: 2));
    final aPrev = (await mixed.getFlashcard(a.savedItemId)).valueOrNull!;
    final aOut = (await mixed.submitReview(a.id, ReviewRating.good, later))
        .valueOrNull!
        .flashcard;
    expect(aOut.state.algorithm, Sm2Algorithm.id);
    expect(aOut.state,
        const Sm2Algorithm().schedule(aPrev.state, ReviewRating.good, later));

    final bOut = (await mixed.submitReview(b.id, ReviewRating.good, later))
        .valueOrNull!
        .flashcard;
    expect(bOut.state.algorithm, FsrsAlgorithm.id);
    expect(bOut.nextReviewTime.difference(later), const Duration(minutes: 10));
  });

  test('due filtering includes FSRS cards by next review time', () async {
    final db = UserDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final e = engineOn(db, fsrsDefault());
    final a = await card(e, 's0');
    final b = await card(e, 's1');
    await e.submitReview(a.id, ReviewRating.good, t0); // due in 10 minutes
    await e.submitReview(b.id, ReviewRating.easy, t0); // due in days
    final soon = t0.add(const Duration(minutes: 10));
    expect((await e.getDueFlashcards(soon)).map((c) => c.id), [a.id]);
    expect(await e.getDueFlashcards(t0.add(const Duration(minutes: 9))),
        isEmpty);
  });

  test('unknown discriminator: ValidationError and the card is unchanged',
      () async {
    final db = UserDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final e = engineOn(db, fsrsDefault());
    final a = await card(e, 's0');
    const foreign = '{"algorithm":"leitner","repetitions":0,'
        '"easeFactor":0.0,"intervalDays":0,"nextReviewAt":null}';
    await (db.update(db.flashcards)..where((t) => t.id.equals(a.id.value)))
        .write(const FlashcardsCompanion(algorithmStateJson: Value(foreign)));
    final r = await e.submitReview(a.id, ReviewRating.good, t0);
    expect(r.errorOrNull, isA<ValidationError>());
    expect(await stateJson(db, a.id), foreign);
    expect(await db.select(db.reviewHistory).get(), isEmpty);
  });

  test('rescheduleFromHistory: unknown card, empty history, bad history',
      () async {
    final db = UserDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final e = engineOn(db, const Sm2Algorithm());
    final fsrs = FsrsAlgorithm();
    expect((await e.rescheduleFromHistory(StableId('x'), fsrs)).errorOrNull,
        isA<NotFoundError>());

    final fresh = await card(e, 's0');
    final out = (await e.rescheduleFromHistory(fresh.id, fsrs)).valueOrNull!;
    expect(out.state, fsrs.initial());
    expect(out.nextReviewTime, fresh.nextReviewTime);

    final bad = await card(e, 's1');
    await e.submitReview(bad.id, ReviewRating.good, t0);
    await db.into(db.reviewHistory).insert(ReviewHistoryCompanion.insert(
        id: 'zz',
        flashcardId: bad.id.value,
        rating: 9,
        reviewedAt: t0.add(const Duration(days: 1)),
        previousNextReviewTime: t0,
        newNextReviewTime: t0,
        lastModified: t0));
    final before = await stateJson(db, bad.id);
    final historyBefore = await db.select(db.reviewHistory).get();
    expect((await e.rescheduleFromHistory(bad.id, fsrs)).errorOrNull,
        isA<ValidationError>());
    expect(await stateJson(db, bad.id), before);
    expect(await db.select(db.reviewHistory).get(), historyBefore);
  });

  // Feature: pm-6-fsrs, Property F8: replaying history equals folding schedule
  // **Validates: PM-6 Requirement 5.5**
  Glados2(any.listWithLengthInRange(1, 10, any.intInRange(0, 6)),
          any.listWithLengthInRange(1, 10, any.intInRange(1, 60 * 24 * 30)),
          ExploreConfig(numRuns: 100))
      .test('rescheduleFromHistory equals folding FSRS over the history',
          (rs, gs) async {
    final db = UserDatabase(NativeDatabase.memory());
    try {
      final e = engineOn(db, const Sm2Algorithm());
      final c = await card(e, 's0');
      final fsrs = FsrsAlgorithm();
      var expected = fsrs.initial();
      var t = t0;
      for (var i = 0; i < rs.length; i++) {
        t = t.add(Duration(minutes: gs[i % gs.length]));
        final rating = ReviewRating.fromValue(rs[i] % 6);
        await e.submitReview(c.id, rating, t);
        expected = fsrs.schedule(expected, rating, t);
      }
      final historyBefore = await db.select(db.reviewHistory).get();
      final out = (await e.rescheduleFromHistory(c.id, fsrs)).valueOrNull!;
      expect(out.state, expected);
      expect(out.nextReviewTime.isAtSameMomentAs(expected.nextReviewAt!),
          isTrue);
      expect(jsonDecode(await stateJson(db, c.id)), expected.toJson());
      expect(await db.select(db.reviewHistory).get(), historyBefore);
    } finally {
      await db.close();
    }
  });
}
