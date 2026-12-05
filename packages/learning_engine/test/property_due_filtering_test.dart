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
  const cardCount = 6;
  final senseMap = {
    for (var i = 0; i < cardCount; i++)
      's$i': WordSense(
          id: StableId('s$i'),
          lexemeId: lexeme.id,
          definitionText: 'definition $i',
          definitionLanguageCode: en,
          senseOrder: i,
          sourceRecordId: src),
  };
  final t0 = DateTime.utc(2024, 1, 1);

  // Feature: language-knowledge-platform, Property 39: Due flashcard filtering
  // **Validates: Requirements 13.4**
  Glados3(
          // Per card: -1 = never reviewed, otherwise reviews with that rating index.
          any.listWithLengthInRange(
              cardCount, cardCount + 1, any.intInRange(-1, 4)),
          // Hours after t0 at which each card is reviewed.
          any.listWithLengthInRange(
              cardCount, cardCount + 1, any.intInRange(0, 24 * 10)),
          // Supplied "now" as hours offset from t0 (may precede all cards).
          any.intInRange(-48, 24 * 40),
          ExploreConfig(numRuns: 100))
      .test('getDueFlashcards returns exactly cards with nextReviewTime <= now',
          (ratings, reviewHours, nowHours) async {
    final db = UserDatabase(NativeDatabase.memory());
    try {
      var counter = 0;
      final engine = DefaultLearningEngine(
        db: db,
        senses: _Senses(senseMap),
        lexemes: _Lexemes({'lex1': lexeme}),
        srsAlgorithm: const Sm2Algorithm(),
        idGenerator: () => 'id${counter++}',
        clock: () => t0,
      );

      final nextTimes = <String, DateTime>{};
      for (var i = 0; i < cardCount; i++) {
        final item = (await engine.saveWordSense(StableId('s$i'))).valueOrNull!;
        var card = (await engine.enableFlashcard(item.id)).valueOrNull!;
        if (ratings[i] >= 0) {
          final rating = ReviewRating.values[ratings[i] % ReviewRating.values.length];
          final at = t0.add(Duration(hours: reviewHours[i]));
          card = (await engine.submitReview(card.id, rating, at))
              .valueOrNull!
              .flashcard;
        }
        nextTimes[card.id.value] = card.nextReviewTime;
      }

      final now = t0.add(Duration(hours: nowHours));
      final due = await engine.getDueFlashcards(now);
      final expected = {
        for (final e in nextTimes.entries)
          if (!e.value.isAfter(now)) e.key
      };
      expect(due.map((c) => c.id.value).toSet(), expected);
      expect(due, hasLength(expected.length));
      for (final c in due) {
        expect(c.nextReviewTime.isAfter(now), isFalse);
      }
    } finally {
      await db.close();
    }
  });
}
