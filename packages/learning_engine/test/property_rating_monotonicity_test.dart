import 'package:glados/glados.dart';
import 'package:learning_engine/src/srs/srs_algorithm.dart';

void main() {
  const algo = Sm2Algorithm();
  final now = DateTime.utc(2024, 1, 1);

  // Feature: language-knowledge-platform, Property 40: Higher rating never schedules earlier
  // **Validates: Requirements 13.6**
  Glados3(any.intInRange(0, 30), any.intInRange(0, 400), any.intInRange(0, 6),
          ExploreConfig(numRuns: 200))
      .test('higher rating never schedules earlier', (reps, interval, seed) {
    // Derive ease factor and rating pair deterministically from generated ints.
    final ease = 1.3 + (seed * 37 % 121) / 50.0; // 1.3 .. 3.72
    final prior = SrsState(
      algorithm: Sm2Algorithm.id,
      repetitions: reps,
      easeFactor: ease,
      intervalDays: interval,
      nextReviewAt: now,
    );
    for (var lo = 0; lo <= 5; lo++) {
      for (var hi = lo + 1; hi <= 5; hi++) {
        final low = algo.schedule(prior, ReviewRating.fromValue(lo), now);
        final high = algo.schedule(prior, ReviewRating.fromValue(hi), now);
        expect(
          high.nextReviewAt!.isBefore(low.nextReviewAt!),
          isFalse,
          reason: 'prior=$prior lo=$lo hi=$hi low=$low high=$high',
        );
      }
    }
  });
}
