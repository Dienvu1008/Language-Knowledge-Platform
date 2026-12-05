import 'package:glados/glados.dart';
import 'package:learning_engine/learning_engine.dart';

void main() {
  const algo = Sm2Algorithm();

  // Feature: language-knowledge-platform, Property 38: SRS next review time is a pure function of state, rating, and time
  // **Validates: Requirements 13.2, 13.3**
  //
  // Picks: [repetitions, easeFactor*100, intervalDays, rating, hasNext].
  Glados2(
    any.listWithLengthInRange(5, 5, any.intInRange(0, 1000)),
    any.intInRange(0, 4102444800000), // epoch ms, 1970..2100
    ExploreConfig(numRuns: 100),
  ).test('schedule is deterministic and next review is strictly after now',
      (picks, nowMs) {
    final now = DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true);
    final previous = SrsState(
      algorithm: Sm2Algorithm.id,
      repetitions: picks[0] % 30,
      easeFactor: 1.3 + (picks[1] % 171) / 100, // 1.30 .. 3.00
      intervalDays: picks[2] % 500,
      nextReviewAt: picks[4].isEven ? null : now.subtract(const Duration(days: 3)),
    );
    final rating = ReviewRating.fromValue(picks[3] % 6);

    final first = algo.schedule(previous, rating, now);
    final second = algo.schedule(previous, rating, now);
    // A fresh instance must agree too (no hidden instance state).
    final third = const Sm2Algorithm().schedule(previous, rating, now);

    expect(second, first);
    expect(third, first);
    expect(second.nextReviewAt, first.nextReviewAt);
    expect(first.nextReviewAt, isNotNull);
    expect(first.nextReviewAt!.isAfter(now), isTrue);
  });
}
