import 'dart:convert';

import 'package:glados/glados.dart';
import 'package:learning_engine/learning_engine.dart';

import 'support/srs_checks.dart';

void main() {
  final start = DateTime.utc(2024, 3, 1, 7, 15);

  SrsState roundTrip(SrsState s) => SrsState.fromJson(
      (jsonDecode(jsonEncode(s.toJson())) as Map).cast<String, Object?>());

  // Feature: pm-6-fsrs, Property F6: SrsState JSON round trip
  // **Validates: PM-6 Requirements 4.1, 4.2**
  Glados2(any.listWithLengthInRange(0, 15, any.intInRange(0, 6)),
          any.listWithLengthInRange(1, 10, any.intInRange(1, 60 * 24 * 90)),
          ExploreConfig(numRuns: 150))
      .test('FSRS and SM-2 states survive toJson/fromJson', (rs, gs) {
    for (final algo in <SrsAlgorithm>[FsrsAlgorithm(), const Sm2Algorithm()]) {
      expect(roundTrip(algo.initial()), algo.initial());
      final (state, _) = reachState(algo, rs, gs, start);
      expect(roundTrip(state), state, reason: '$state');
    }
  });

  test('MVP SM-2 JSON parses unchanged and re-serializes identically', () {
    const mvp = '{"algorithm":"sm2","repetitions":3,"easeFactor":2.6,'
        '"intervalDays":16,"nextReviewAt":"2024-01-17T00:00:00.000Z"}';
    final s = SrsState.fromJson((jsonDecode(mvp) as Map).cast<String, Object?>());
    expect(s.algorithmData, isEmpty);
    expect(jsonEncode(s.toJson()), mvp);
  });

  test('a non-map algorithmData is rejected', () {
    expect(
        () => SrsState.fromJson({
              'algorithm': 'fsrs',
              'repetitions': 0,
              'easeFactor': 0.0,
              'intervalDays': 0,
              'algorithmData': [1, 2],
            }),
        throwsFormatException);
  });

  test('equality compares algorithmData deeply', () {
    SrsState s(double stability) => SrsState(
        algorithm: 'fsrs',
        repetitions: 1,
        easeFactor: 0,
        intervalDays: 1,
        algorithmData: {'stability': stability});
    expect(s(1.5), s(1.5));
    expect(s(1.5).hashCode, s(1.5).hashCode);
    expect(s(1.5), isNot(s(2.5)));
  });
}
