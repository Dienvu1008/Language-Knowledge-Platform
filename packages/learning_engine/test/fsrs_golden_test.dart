import 'package:learning_engine/learning_engine.dart';
import 'package:test/test.dart';

/// Golden values from the reference implementation
/// open-spaced-repetition/py-fsrs, `tests/test_basic.py` on the `main`
/// branch as fetched on 2026-12-10 (FSRS-6, 21 parameters, fuzzing off).
/// PM-6 Requirement 6.1.
void main() {
  FsrsGrade g(String c) => switch (c) {
        'A' => FsrsGrade.again,
        'H' => FsrsGrade.hard,
        'G' => FsrsGrade.good,
        _ => FsrsGrade.easy,
      };

  Map<String, Object?> data(SrsState s) => s.algorithmData;

  test('test_review_card: day intervals of Good x6, Again x2, Good x5', () {
    final fsrs = FsrsAlgorithm();
    var state = fsrs.initial();
    var t = DateTime.utc(2022, 11, 29, 12, 30);
    final intervals = <int>[];
    for (final c in 'GGGGGGAAGGGGG'.split('')) {
      state = fsrs.schedule(state, reviewRatingOf(g(c)), t);
      intervals.add(state.nextReviewAt!.difference(t).inDays);
      t = state.nextReviewAt!;
    }
    expect(intervals, [0, 2, 11, 46, 163, 498, 0, 0, 2, 4, 7, 12, 21]);
  });

  test('test_memo_state: stability and difficulty after Again, Good x5', () {
    final fsrs = FsrsAlgorithm();
    var state = fsrs.initial();
    var t = DateTime.utc(2022, 11, 29, 12, 30);
    const offsets = [0, 0, 1, 3, 8, 21];
    final grades = 'AGGGGG'.split('');
    for (var i = 0; i < grades.length; i++) {
      t = t.add(Duration(days: offsets[i]));
      state = fsrs.schedule(state, reviewRatingOf(g(grades[i])), t);
    }
    expect(data(state)['stability'] as double, closeTo(53.62691, 1e-4));
    expect(data(state)['difficulty'] as double, closeTo(6.3574867, 1e-4));
  });

  test('test_repeated_correct_reviews: ten Easy reviews give difficulty 1',
      () {
    final fsrs = FsrsAlgorithm();
    var state = fsrs.initial();
    for (var i = 0; i < 10; i++) {
      final t = DateTime.utc(2022, 11, 29, 12, 30, 0, 0, i);
      state = fsrs.schedule(state, ReviewRating.easy, t);
    }
    expect(data(state)['difficulty'], 1.0);
  });
}
