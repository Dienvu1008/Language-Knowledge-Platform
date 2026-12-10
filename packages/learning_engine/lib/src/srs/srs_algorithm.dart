import 'package:collection/collection.dart';

/// A recall-quality rating for one flashcard review (SM-2 scale, 0 to 5).
enum ReviewRating {
  /// Complete blackout.
  blackout(0),

  /// Incorrect; the answer felt familiar once shown.
  incorrect(1),

  /// Incorrect; the answer seemed easy to recall once shown.
  almost(2),

  /// Correct, but with serious difficulty.
  hard(3),

  /// Correct, after some hesitation.
  good(4),

  /// Perfect response.
  easy(5);

  const ReviewRating(this.value);

  /// Numeric quality `q` in 0..5.
  final int value;

  /// True when the rating counts as a successful recall (`q >= 3`).
  bool get isPass => value >= 3;

  /// Returns the rating for [value], or throws [RangeError] outside 0..5.
  static ReviewRating fromValue(int value) {
    for (final r in values) {
      if (r.value == value) return r;
    }
    throw RangeError.range(value, 0, 5, 'value');
  }
}

/// Scheduling state of one flashcard, owned by one [SrsAlgorithm].
///
/// Stored as JSON in `FLASHCARD.algorithm_state_json`. The [algorithm]
/// discriminator lets rows written by one algorithm survive a switch to
/// another without a schema migration.
class SrsState {
  const SrsState({
    required this.algorithm,
    required this.repetitions,
    required this.easeFactor,
    required this.intervalDays,
    this.nextReviewAt,
    this.algorithmData = const {},
  });

  /// Discriminator naming the algorithm that produced this state.
  final String algorithm;

  /// Reviews counted by the algorithm. For SM-2, consecutive successful
  /// reviews; for FSRS, all reviews.
  final int repetitions;

  /// SM-2 ease factor, never below [Sm2Algorithm.minEaseFactor] in SM-2
  /// states. Other algorithms write 0.0 and ignore it.
  final double easeFactor;

  /// Current interval in whole days (0 for intervals shorter than a day).
  final int intervalDays;

  /// When the card is next due. Null until the first review.
  final DateTime? nextReviewAt;

  /// Algorithm-specific fields with JSON-safe values (strings, numbers,
  /// booleans, null). Empty for SM-2. Written to JSON only when not empty,
  /// so SM-2 JSON is unchanged from the MVP format.
  final Map<String, Object?> algorithmData;

  static const _deep = DeepCollectionEquality();

  /// Parses a state produced by [toJson]. Throws [FormatException] on
  /// missing or mistyped fields.
  factory SrsState.fromJson(Map<String, Object?> json) {
    final algorithm = json['algorithm'];
    final repetitions = json['repetitions'];
    final ease = json['easeFactor'];
    final interval = json['intervalDays'];
    final next = json['nextReviewAt'];
    final data = json['algorithmData'];
    if (algorithm is! String ||
        repetitions is! int ||
        ease is! num ||
        interval is! int ||
        (next != null && next is! String) ||
        (data != null && data is! Map)) {
      throw FormatException('Invalid SRS state JSON: $json');
    }
    return SrsState(
      algorithm: algorithm,
      repetitions: repetitions,
      easeFactor: ease.toDouble(),
      intervalDays: interval,
      nextReviewAt: next == null ? null : DateTime.parse(next as String),
      algorithmData: data == null
          ? const {}
          : Map<String, Object?>.unmodifiable(
              (data as Map).cast<String, Object?>()),
    );
  }

  Map<String, Object?> toJson() => {
        'algorithm': algorithm,
        'repetitions': repetitions,
        'easeFactor': easeFactor,
        'intervalDays': intervalDays,
        'nextReviewAt': nextReviewAt?.toUtc().toIso8601String(),
        if (algorithmData.isNotEmpty) 'algorithmData': algorithmData,
      };

  @override
  bool operator ==(Object other) =>
      other is SrsState &&
      other.algorithm == algorithm &&
      other.repetitions == repetitions &&
      other.easeFactor == easeFactor &&
      other.intervalDays == intervalDays &&
      other.nextReviewAt == nextReviewAt &&
      _deep.equals(other.algorithmData, algorithmData);

  @override
  int get hashCode => Object.hash(algorithm, repetitions, easeFactor,
      intervalDays, nextReviewAt, _deep.hash(algorithmData));

  @override
  String toString() => 'SrsState($algorithm, reps=$repetitions, '
      'ease=$easeFactor, interval=${intervalDays}d, next=$nextReviewAt'
      '${algorithmData.isEmpty ? '' : ', data=$algorithmData'})';
}

/// A spaced-repetition scheduling algorithm.
///
/// Implementations must be pure: the result depends only on the arguments,
/// and `nextReviewAt` is always strictly after `now`.
abstract class SrsAlgorithm {
  /// State of a card that has never been reviewed.
  SrsState initial();

  /// Computes the state after reviewing a card with [rating] at [now].
  SrsState schedule(SrsState previous, ReviewRating rating, DateTime now);
}

/// SM-2 (SuperMemo 2) scheduling.
///
/// - Fail (`q < 3`): repetitions reset to 0, interval 1 day.
/// - Pass: interval is 1 day, then 6 days, then `previous * easeFactor`
///   (rounded, and at least one day longer than the previous interval).
/// - Ease factor changes by `0.1 - (5-q) * (0.08 + (5-q) * 0.02)` for every
///   rating, floored at 1.3. Applying the delta to failures as well keeps the
///   ease factor increasing with the rating. The interval uses the updated
///   ease factor. Both choices keep the next review time non-decreasing in
///   the rating for any fixed prior state (Property 40).
class Sm2Algorithm implements SrsAlgorithm {
  const Sm2Algorithm();

  static const String id = 'sm2';
  static const double minEaseFactor = 1.3;
  static const double initialEaseFactor = 2.5;

  @override
  SrsState initial() => const SrsState(
        algorithm: id,
        repetitions: 0,
        easeFactor: initialEaseFactor,
        intervalDays: 0,
      );

  @override
  SrsState schedule(SrsState previous, ReviewRating rating, DateTime now) {
    if (previous.algorithm != id) {
      throw ArgumentError.value(
          previous.algorithm, 'previous.algorithm', 'not an $id state');
    }
    final gap = 5 - rating.value;
    final delta = 0.1 - gap * (0.08 + gap * 0.02);
    final ease = previous.easeFactor + delta < minEaseFactor
        ? minEaseFactor
        : previous.easeFactor + delta;

    final int repetitions;
    final int interval;
    if (rating.isPass) {
      repetitions = previous.repetitions + 1;
      if (repetitions == 1) {
        interval = 1;
      } else if (repetitions == 2) {
        interval = 6;
      } else {
        final grown = (previous.intervalDays * ease).round();
        final minimum = previous.intervalDays + 1;
        interval = grown > minimum ? grown : minimum;
      }
    } else {
      repetitions = 0;
      interval = 1;
    }

    return SrsState(
      algorithm: id,
      repetitions: repetitions,
      easeFactor: ease,
      intervalDays: interval,
      nextReviewAt: now.add(Duration(days: interval)),
    );
  }
}
