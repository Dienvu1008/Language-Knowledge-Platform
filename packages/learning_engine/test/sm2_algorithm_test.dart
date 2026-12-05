import 'dart:convert';

import 'package:learning_engine/learning_engine.dart';
import 'package:test/test.dart';

void main() {
  const sm2 = Sm2Algorithm();
  final t0 = DateTime.utc(2025, 1, 1, 8);

  group('Sm2Algorithm worked examples', () {
    test('initial state', () {
      final s = sm2.initial();
      expect(s.algorithm, 'sm2');
      expect(s.repetitions, 0);
      expect(s.easeFactor, 2.5);
      expect(s.nextReviewAt, isNull);
    });

    test('first review, perfect: 1 day, ease 2.6', () {
      final s = sm2.schedule(sm2.initial(), ReviewRating.easy, t0);
      expect(s.repetitions, 1);
      expect(s.intervalDays, 1);
      expect(s.easeFactor, closeTo(2.6, 1e-9));
      expect(s.nextReviewAt, t0.add(const Duration(days: 1)));
    });

    test('consecutive passes: 1, 6, then interval * ease', () {
      var s = sm2.schedule(sm2.initial(), ReviewRating.easy, t0); // 1d, 2.6
      s = sm2.schedule(s, ReviewRating.easy, t0); // 6d, 2.7
      expect(s.intervalDays, 6);
      expect(s.easeFactor, closeTo(2.7, 1e-9));
      s = sm2.schedule(s, ReviewRating.good, t0); // ease unchanged, 6*2.7=16.2
      expect(s.repetitions, 3);
      expect(s.easeFactor, closeTo(2.7, 1e-9));
      expect(s.intervalDays, 16);
    });

    test('fail after passes resets repetitions and interval', () {
      var s = sm2.schedule(sm2.initial(), ReviewRating.easy, t0);
      s = sm2.schedule(s, ReviewRating.easy, t0);
      s = sm2.schedule(s, ReviewRating.incorrect, t0);
      expect(s.repetitions, 0);
      expect(s.intervalDays, 1);
      // 2.7 + (0.1 - 4 * (0.08 + 4 * 0.02)) = 2.7 - 0.54
      expect(s.easeFactor, closeTo(2.16, 1e-9));
      expect(s.nextReviewAt, t0.add(const Duration(days: 1)));
    });

    test('ease factor is floored at 1.3', () {
      var s = sm2.initial();
      for (var i = 0; i < 10; i++) {
        s = sm2.schedule(s, ReviewRating.blackout, t0);
      }
      expect(s.easeFactor, Sm2Algorithm.minEaseFactor);
      s = sm2.schedule(s, ReviewRating.hard, t0);
      expect(s.easeFactor, Sm2Algorithm.minEaseFactor);
    });

    test('passing interval always grows past the sixth day', () {
      var s = sm2.initial();
      var previous = 0;
      for (var i = 0; i < 8; i++) {
        s = sm2.schedule(s, ReviewRating.hard, t0);
        if (i >= 1) expect(s.intervalDays, greaterThan(previous));
        previous = s.intervalDays;
      }
    });
  });

  group('contract', () {
    test('schedule is deterministic and next review is after now', () {
      for (final r in ReviewRating.values) {
        final a = sm2.schedule(sm2.initial(), r, t0);
        final b = sm2.schedule(sm2.initial(), r, t0);
        expect(a, b);
        expect(a.nextReviewAt!.isAfter(t0), isTrue);
      }
    });

    test('higher rating never schedules earlier from the same state', () {
      var s = sm2.initial();
      for (var step = 0; step < 6; step++) {
        DateTime? prev;
        for (final r in ReviewRating.values) {
          final next = sm2.schedule(s, r, t0).nextReviewAt!;
          if (prev != null) expect(next.isBefore(prev), isFalse);
          prev = next;
        }
        s = sm2.schedule(s, ReviewRating.good, t0);
      }
    });

    test('rejects state from another algorithm', () {
      const other = SrsState(
          algorithm: 'fsrs', repetitions: 0, easeFactor: 2.5, intervalDays: 0);
      expect(() => sm2.schedule(other, ReviewRating.good, t0),
          throwsArgumentError);
    });
  });

  group('JSON state', () {
    test('round-trips with algorithm discriminator', () {
      final s = sm2.schedule(sm2.initial(), ReviewRating.good, t0);
      final text = jsonEncode(s.toJson());
      final json = jsonDecode(text) as Map<String, Object?>;
      expect(json['algorithm'], 'sm2');
      expect(SrsState.fromJson(json), s);
    });

    test('initial state round-trips with null next review', () {
      final s = sm2.initial();
      expect(SrsState.fromJson(s.toJson()), s);
    });

    test('malformed JSON throws FormatException', () {
      expect(() => SrsState.fromJson({'algorithm': 'sm2'}),
          throwsFormatException);
    });
  });

  group('ReviewRating', () {
    test('fromValue and isPass', () {
      expect(ReviewRating.fromValue(3), ReviewRating.hard);
      expect(ReviewRating.hard.isPass, isTrue);
      expect(ReviewRating.almost.isPass, isFalse);
      expect(() => ReviewRating.fromValue(6), throwsRangeError);
    });
  });
}
