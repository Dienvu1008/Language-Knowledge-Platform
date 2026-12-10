import 'package:learning_engine/learning_engine.dart';
import 'package:test/test.dart';

void main() {
  final t0 = DateTime.utc(2024, 1, 1, 8);

  group('rating mapping', () {
    test('0..2 are Again, 3 Hard, 4 Good, 5 Easy', () {
      expect(
          ReviewRating.values.map(fsrsGradeOf),
          [
            FsrsGrade.again,
            FsrsGrade.again,
            FsrsGrade.again,
            FsrsGrade.hard,
            FsrsGrade.good,
            FsrsGrade.easy,
          ]);
    });

    test('grade -> rating -> grade is the identity', () {
      for (final g in FsrsGrade.values) {
        expect(fsrsGradeOf(reviewRatingOf(g)), g);
      }
    });

    test('failing ratings give identical schedules', () {
      final fsrs = FsrsAlgorithm();
      final s = fsrs.schedule(fsrs.initial(), ReviewRating.good, t0);
      final later = t0.add(const Duration(days: 3));
      final results = [
        ReviewRating.blackout,
        ReviewRating.incorrect,
        ReviewRating.almost,
      ].map((r) => fsrs.schedule(s, r, later)).toSet();
      expect(results, hasLength(1));
    });
  });

  group('constructor validation', () {
    test('wrong parameter count is rejected', () {
      expect(
          () => FsrsAlgorithm(parameters: List.filled(19, 1.0)),
          throwsA(isA<ArgumentError>().having(
              (e) => e.message, 'message', contains('expected 21'))));
    });

    test('every out-of-bounds index is named', () {
      final p = List.of(FsrsAlgorithm.defaultParameters);
      p[4] = 20.0;
      p[20] = 0.0;
      expect(
          () => FsrsAlgorithm(parameters: p),
          throwsA(isA<ArgumentError>().having((e) => e.message, 'message',
              allOf(contains('parameters[4]'), contains('parameters[20]')))));
    });

    test('retention must be in (0, 1)', () {
      for (final r in [0.0, 1.0, -0.1, 1.5, double.nan]) {
        expect(() => FsrsAlgorithm(desiredRetention: r), throwsArgumentError,
            reason: 'retention $r');
      }
      expect(FsrsAlgorithm(desiredRetention: 0.97).desiredRetention, 0.97);
    });

    test('maximum interval must be at least one day', () {
      expect(() => FsrsAlgorithm(maximumIntervalDays: 0), throwsArgumentError);
    });

    test('steps must be positive, at most 12 hours and non-decreasing', () {
      expect(() => FsrsAlgorithm(learningSteps: const [Duration.zero]),
          throwsArgumentError);
      expect(() => FsrsAlgorithm(learningSteps: const [Duration(hours: 13)]),
          throwsArgumentError);
      expect(
          () => FsrsAlgorithm(learningSteps: const [
                Duration(minutes: 10),
                Duration(minutes: 1),
              ]),
          throwsArgumentError);
      expect(
          () => FsrsAlgorithm(relearningSteps: const [Duration(seconds: -1)]),
          throwsArgumentError);
    });
  });

  group('scheduling', () {
    test('initial state is a learning card with no memory state', () {
      final s = FsrsAlgorithm().initial();
      expect(s.algorithm, FsrsAlgorithm.id);
      expect(s.repetitions, 0);
      expect(s.easeFactor, 0.0);
      expect(s.nextReviewAt, isNull);
      expect(s.algorithmData, {
        'phase': 'learning',
        'step': 0,
        'stability': null,
        'difficulty': null,
        'lastReview': null,
      });
    });

    test('learning steps: Again 1 min, Hard 5.5 min, Good 10 min, Easy days',
        () {
      final fsrs = FsrsAlgorithm();
      Duration after(ReviewRating r) =>
          fsrs.schedule(fsrs.initial(), r, t0).nextReviewAt!.difference(t0);
      expect(after(ReviewRating.incorrect), const Duration(minutes: 1));
      expect(after(ReviewRating.hard), const Duration(minutes: 5, seconds: 30));
      expect(after(ReviewRating.good), const Duration(minutes: 10));
      final easy = fsrs.schedule(fsrs.initial(), ReviewRating.easy, t0);
      expect(easy.algorithmData['phase'], 'review');
      expect(easy.intervalDays, greaterThanOrEqualTo(1));
    });

    test('empty step lists schedule whole days only', () {
      final fsrs = FsrsAlgorithm(learningSteps: const [], relearningSteps: const []);
      var s = fsrs.initial();
      var t = t0;
      for (final r in [
        ReviewRating.incorrect,
        ReviewRating.good,
        ReviewRating.blackout,
        ReviewRating.hard,
      ]) {
        s = fsrs.schedule(s, r, t);
        expect(s.algorithmData['phase'], 'review');
        expect(s.nextReviewAt!.difference(t).inDays, greaterThanOrEqualTo(1));
        t = s.nextReviewAt!;
      }
    });

    test('review Again moves to relearning, then Good returns to review', () {
      final fsrs = FsrsAlgorithm();
      var s = fsrs.schedule(fsrs.initial(), ReviewRating.easy, t0);
      final t1 = s.nextReviewAt!;
      s = fsrs.schedule(s, ReviewRating.blackout, t1);
      expect(s.algorithmData['phase'], 'relearning');
      expect(s.nextReviewAt!.difference(t1), const Duration(minutes: 10));
      s = fsrs.schedule(s, ReviewRating.good, s.nextReviewAt!);
      expect(s.algorithmData['phase'], 'review');
    });

    test('a step list shortened after a config change goes to review', () {
      final long = FsrsAlgorithm(learningSteps: const [
        Duration(minutes: 1),
        Duration(minutes: 10),
        Duration(minutes: 30),
      ]);
      var s = long.schedule(long.initial(), ReviewRating.good, t0);
      s = long.schedule(s, ReviewRating.good, t0.add(const Duration(minutes: 10)));
      expect(s.algorithmData['step'], 2);
      final short = FsrsAlgorithm(learningSteps: const [Duration(minutes: 1)]);
      final next =
          short.schedule(s, ReviewRating.hard, t0.add(const Duration(hours: 1)));
      expect(next.algorithmData['phase'], 'review');
    });

    test('now before lastReview counts as the same day', () {
      final fsrs = FsrsAlgorithm();
      final s = fsrs.schedule(fsrs.initial(), ReviewRating.easy, t0);
      final earlier = t0.subtract(const Duration(days: 2));
      final r = fsrs.schedule(s, ReviewRating.good, earlier);
      expect(r.nextReviewAt!.isAfter(earlier), isTrue);
      expect((r.algorithmData['stability'] as double),
          greaterThanOrEqualTo(s.algorithmData['stability'] as double));
    });

    test('local-time input is scheduled in UTC', () {
      final fsrs = FsrsAlgorithm();
      final local = DateTime(2024, 1, 1, 8);
      final r = fsrs.schedule(fsrs.initial(), ReviewRating.good, local);
      expect(r.nextReviewAt!.isUtc, isTrue);
      expect(r.nextReviewAt!.difference(local), const Duration(minutes: 10));
    });

    test('a non-FSRS state is rejected', () {
      expect(
          () => FsrsAlgorithm()
              .schedule(const Sm2Algorithm().initial(), ReviewRating.good, t0),
          throwsArgumentError);
    });

    test('malformed algorithmData is a FormatException', () {
      SrsState withData(Map<String, Object?> d) => SrsState(
          algorithm: FsrsAlgorithm.id,
          repetitions: 1,
          easeFactor: 0,
          intervalDays: 0,
          algorithmData: d);
      final fsrs = FsrsAlgorithm();
      for (final d in <Map<String, Object?>>[
        {},
        {'phase': 'nope'},
        {'phase': 'learning', 'step': 'one'},
        {'phase': 'learning', 'step': 0, 'stability': 'x'},
        {'phase': 'learning', 'step': 0, 'lastReview': 'not a date'},
        {'phase': 'review', 'step': null, 'stability': null, 'difficulty': 5},
      ]) {
        expect(() => fsrs.schedule(withData(d), ReviewRating.good, t0),
            throwsFormatException,
            reason: '$d');
      }
    });
  });
}
