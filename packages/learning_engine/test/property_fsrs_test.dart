import 'package:glados/glados.dart';
import 'package:learning_engine/learning_engine.dart';

import 'support/srs_checks.dart';

void main() {
  final start = DateTime.utc(2024, 1, 1, 9);

  // Ratings 0..5 and gaps from 1 minute to about 60 days.
  final ratings = any.listWithLengthInRange(0, 12, any.intInRange(0, 6));
  final gaps = any.listWithLengthInRange(1, 12, any.intInRange(1, 60 * 24 * 60));

  // Feature: pm-6-fsrs, Property F1: FSRS scheduling is pure
  // Feature: pm-6-fsrs, Property F2: next review is strictly after now
  // Also Property 38 of the platform spec, run on FSRS.
  // **Validates: PM-6 Requirements 3.1, 3.2, 6.2**
  Glados3(ratings, gaps, any.intInRange(0, 6), ExploreConfig(numRuns: 150))
      .test('pure and strictly after now on reachable states',
          (rs, gs, next) {
    final (state, t) = reachState(FsrsAlgorithm(), rs, gs, start);
    final now = t.add(Duration(minutes: gs.first));
    expectPureAndAfterNow(
        FsrsAlgorithm.new, state, ReviewRating.fromValue(next % 6), now);
  });

  // Feature: pm-6-fsrs, Property F3: higher rating never schedules earlier
  // Also Property 40 of the platform spec, run on FSRS.
  // **Validates: PM-6 Requirements 3.3, 6.2**
  Glados2(ratings, gaps, ExploreConfig(numRuns: 150))
      .test('rating monotonicity on reachable states', (rs, gs) {
    final fsrs = FsrsAlgorithm();
    final (state, t) = reachState(fsrs, rs, gs, start);
    expectRatingMonotone(fsrs, state, t.add(Duration(minutes: gs.last)));
  });

  // The same shared checks on SM-2, so both algorithms go through one path.
  // **Validates: PM-6 Requirement 6.2**
  Glados2(ratings, gaps, ExploreConfig(numRuns: 100))
      .test('shared checks also hold for SM-2', (rs, gs) {
    const sm2 = Sm2Algorithm();
    final (state, t) = reachState(sm2, rs, gs, start);
    final now = t.add(Duration(minutes: gs.first));
    expectPureAndAfterNow(() => const Sm2Algorithm(), state, ReviewRating.good, now);
    expectRatingMonotone(sm2, state, now);
  });

  // Feature: pm-6-fsrs, Property F4: higher desired retention never gives a longer interval
  // **Validates: PM-6 Requirement 3.4**
  Glados3(ratings, gaps, any.intInRange(70, 98), ExploreConfig(numRuns: 150))
      .test('retention ordering of day-based intervals', (rs, gs, pct) {
    final lowR = FsrsAlgorithm(desiredRetention: pct / 100);
    final highR = FsrsAlgorithm(desiredRetention: (pct + 1) / 100);
    // Reach the state with one configuration so both see the same prior.
    final (state, t) = reachState(lowR, rs, gs, start);
    final now = t.add(Duration(minutes: gs.first));
    for (final r in ReviewRating.values) {
      final a = lowR.schedule(state, r, now);
      final b = highR.schedule(state, r, now);
      if (a.algorithmData['phase'] == 'review' &&
          b.algorithmData['phase'] == 'review') {
        expect(b.intervalDays, lessThanOrEqualTo(a.intervalDays),
            reason: 'r=$r low=$a high=$b');
      }
    }
  });

  // Feature: pm-6-fsrs, Property F5: difficulty, stability and interval bounds
  // **Validates: PM-6 Requirement 1.7**
  Glados3(any.listWithLengthInRange(21, 22, any.intInRange(0, 1001)), ratings,
          gaps, ExploreConfig(numRuns: 150))
      .test('bounds hold for in-bounds parameter sets', (ps, rs, gs) {
    final params = [
      for (var i = 0; i < 21; i++)
        FsrsAlgorithm.lowerBounds[i] +
            (FsrsAlgorithm.upperBounds[i] - FsrsAlgorithm.lowerBounds[i]) *
                ps[i] /
                1000,
    ];
    final fsrs = FsrsAlgorithm(parameters: params, maximumIntervalDays: 3650);
    var state = fsrs.initial();
    var t = start;
    for (var i = 0; i < rs.length; i++) {
      t = t.add(Duration(minutes: gs[i % gs.length]));
      state = fsrs.schedule(state, ReviewRating.fromValue(rs[i] % 6), t);
      final s = state.algorithmData['stability'] as double;
      final d = state.algorithmData['difficulty'] as double;
      expect(d, inInclusiveRange(1.0, 10.0));
      expect(s, greaterThanOrEqualTo(FsrsAlgorithm.minStability));
      expect(s.isFinite, isTrue);
      if (state.algorithmData['phase'] == 'review') {
        expect(state.intervalDays, inInclusiveRange(1, 3650));
      }
      expect(state.nextReviewAt!.isAfter(t), isTrue);
    }
  });
}
