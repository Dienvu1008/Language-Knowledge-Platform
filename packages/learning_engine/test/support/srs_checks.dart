import 'package:learning_engine/learning_engine.dart';
import 'package:test/test.dart';

/// Shared checks for the platform's SRS properties, run against any
/// [SrsAlgorithm] (PM-6 Requirement 6.2).

/// Property 38 and the strictly-after-now rule: [make] builds a fresh
/// instance with the same configuration each call.
void expectPureAndAfterNow(SrsAlgorithm Function() make, SrsState previous,
    ReviewRating rating, DateTime now) {
  final algo = make();
  final first = algo.schedule(previous, rating, now);
  final second = algo.schedule(previous, rating, now);
  final third = make().schedule(previous, rating, now);
  expect(second, first, reason: 'same instance, same inputs');
  expect(third, first, reason: 'fresh instance, same inputs');
  expect(first.nextReviewAt, isNotNull);
  expect(first.nextReviewAt!.isAfter(now), isTrue,
      reason: 'next=${first.nextReviewAt} now=$now prior=$previous');
}

/// Property 40: for every pair of ratings lo < hi, the higher rating is not
/// scheduled earlier.
void expectRatingMonotone(SrsAlgorithm algo, SrsState prior, DateTime now) {
  for (var lo = 0; lo <= 5; lo++) {
    for (var hi = lo + 1; hi <= 5; hi++) {
      final low = algo.schedule(prior, ReviewRating.fromValue(lo), now);
      final high = algo.schedule(prior, ReviewRating.fromValue(hi), now);
      expect(high.nextReviewAt!.isBefore(low.nextReviewAt!), isFalse,
          reason: 'prior=$prior lo=$lo hi=$hi low=$low high=$high');
    }
  }
}

/// A reachable state of [algo] after reviewing with [ratings] (each taken
/// modulo 6), waiting the matching entry of [gapsMinutes] before each
/// review. Returns the state and the time of the last review.
(SrsState, DateTime) reachState(SrsAlgorithm algo, List<int> ratings,
    List<int> gapsMinutes, DateTime start) {
  var state = algo.initial();
  var t = start;
  for (var i = 0; i < ratings.length; i++) {
    t = t.add(Duration(minutes: gapsMinutes[i % gapsMinutes.length]));
    state = algo.schedule(state, ReviewRating.fromValue(ratings[i] % 6), t);
  }
  return (state, t);
}
