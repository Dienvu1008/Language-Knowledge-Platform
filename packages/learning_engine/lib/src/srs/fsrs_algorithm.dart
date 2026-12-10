import 'dart:math' as math;

import 'srs_algorithm.dart';

/// The four FSRS grades.
enum FsrsGrade {
  again(1),
  hard(2),
  good(3),
  easy(4);

  const FsrsGrade(this.value);

  /// Numeric grade `G` in 1..4 used by the FSRS formulas.
  final int value;
}

/// Maps the 0 to 5 [ReviewRating] to an [FsrsGrade]: 0 to 2 are Again,
/// 3 Hard, 4 Good, 5 Easy. Failing ratings (`isPass == false`) are Again.
FsrsGrade fsrsGradeOf(ReviewRating rating) => switch (rating) {
      ReviewRating.blackout ||
      ReviewRating.incorrect ||
      ReviewRating.almost =>
        FsrsGrade.again,
      ReviewRating.hard => FsrsGrade.hard,
      ReviewRating.good => FsrsGrade.good,
      ReviewRating.easy => FsrsGrade.easy,
    };

/// The [ReviewRating] an app submits for an FSRS button. For every grade,
/// `fsrsGradeOf(reviewRatingOf(g)) == g`.
ReviewRating reviewRatingOf(FsrsGrade grade) => switch (grade) {
      FsrsGrade.again => ReviewRating.incorrect,
      FsrsGrade.hard => ReviewRating.hard,
      FsrsGrade.good => ReviewRating.good,
      FsrsGrade.easy => ReviewRating.easy,
    };

/// FSRS card phase.
enum FsrsPhase { learning, review, relearning }

/// FSRS-6 scheduling.
///
/// The formulas and phase transitions follow the reference implementation
/// `open-spaced-repetition/py-fsrs` (`fsrs/scheduler.py`, MIT license),
/// reimplemented here without interval fuzz so that [schedule] is a pure
/// function of its arguments (Requirement 13.5).
///
/// State lives in [SrsState.algorithmData] under the keys `phase`, `step`,
/// `stability`, `difficulty` and `lastReview`.
class FsrsAlgorithm implements SrsAlgorithm {
  /// Creates a scheduler. Throws [ArgumentError] when [parameters] is not 21
  /// values within [lowerBounds] and [upperBounds], when [desiredRetention]
  /// is outside (0, 1), when [maximumIntervalDays] is below 1, or when a step
  /// list is not non-decreasing with every step in (0, 12 hours].
  FsrsAlgorithm({
    List<double> parameters = defaultParameters,
    this.desiredRetention = 0.9,
    List<Duration> learningSteps = const [
      Duration(minutes: 1),
      Duration(minutes: 10),
    ],
    List<Duration> relearningSteps = const [Duration(minutes: 10)],
    this.maximumIntervalDays = 36500,
  })  : parameters = List.unmodifiable(parameters),
        learningSteps = List.unmodifiable(learningSteps),
        relearningSteps = List.unmodifiable(relearningSteps) {
    _validateParameters(parameters);
    if (!(desiredRetention > 0 && desiredRetention < 1)) {
      throw ArgumentError.value(desiredRetention, 'desiredRetention',
          'must be greater than 0 and less than 1');
    }
    if (maximumIntervalDays < 1) {
      throw ArgumentError.value(
          maximumIntervalDays, 'maximumIntervalDays', 'must be at least 1');
    }
    _validateSteps(learningSteps, 'learningSteps');
    _validateSteps(relearningSteps, 'relearningSteps');
    _decay = -parameters[20];
    _factor = math.pow(0.9, 1 / _decay) - 1;
  }

  /// Discriminator of FSRS states.
  static const String id = 'fsrs';

  /// FSRS-6 default parameters `w[0..20]` (py-fsrs `DEFAULT_PARAMETERS`).
  static const List<double> defaultParameters = [
    0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194, 0.001, 1.8722, //
    0.1666, 0.796, 1.4835, 0.0614, 0.2629, 1.6483, 0.6014, 1.8729, 0.5425,
    0.0912, 0.0658, 0.1542,
  ];

  /// Lower bounds of each parameter (py-fsrs `LOWER_BOUNDS_PARAMETERS`).
  static const List<double> lowerBounds = [
    minStability, minStability, minStability, minStability, 1.0, 0.001, //
    0.001, 0.001, 0.0, 0.0, 0.001, 0.001, 0.001, 0.001, 0.0, 0.0, 1.0, 0.0,
    0.0, 0.0, 0.1,
  ];

  /// Upper bounds of each parameter (py-fsrs `UPPER_BOUNDS_PARAMETERS`).
  static const List<double> upperBounds = [
    100.0, 100.0, 100.0, 100.0, 10.0, 4.0, 4.0, 0.75, 4.5, 0.8, 3.5, 5.0, //
    0.25, 0.9, 4.0, 1.0, 6.0, 2.0, 2.0, 0.8, 0.8,
  ];

  static const double minStability = 0.001;
  static const double minDifficulty = 1.0;
  static const double maxDifficulty = 10.0;

  /// Longest allowed learning or relearning step.
  static const Duration maxStep = Duration(hours: 12);

  final List<double> parameters;
  final double desiredRetention;
  final List<Duration> learningSteps;
  final List<Duration> relearningSteps;
  final int maximumIntervalDays;

  late final double _decay;
  late final double _factor;

  List<double> get _w => parameters;

  @override
  SrsState initial() => const SrsState(
        algorithm: id,
        repetitions: 0,
        easeFactor: 0.0,
        intervalDays: 0,
        algorithmData: {
          'phase': 'learning',
          'step': 0,
          'stability': null,
          'difficulty': null,
          'lastReview': null,
        },
      );

  /// Predicted recall probability of a card with [stability] after
  /// [elapsedDays] whole days.
  double retrievability(double stability, int elapsedDays) =>
      math.pow(1 + _factor * math.max(0, elapsedDays) / stability, _decay)
          .toDouble();

  @override
  SrsState schedule(SrsState previous, ReviewRating rating, DateTime now) {
    if (previous.algorithm != id) {
      throw ArgumentError.value(
          previous.algorithm, 'previous.algorithm', 'not an $id state');
    }
    final card = _FsrsCard.fromData(previous.algorithmData);
    final g = fsrsGradeOf(rating).value;
    final at = now.toUtc();
    final int? daysSince = card.lastReview == null
        ? null
        : _floorDays(at.difference(card.lastReview!));
    final sameDay = daysSince != null && daysSince < 1;

    var phase = card.phase;
    int? step = card.step;
    double? s = card.stability;
    double? d = card.difficulty;
    Duration interval;

    double longTermStability() =>
        _nextStability(d!, s!, retrievability(s, daysSince ?? 0), g);

    Duration days() => Duration(days: _nextIntervalDays(s!));

    switch (phase) {
      case FsrsPhase.learning || FsrsPhase.relearning:
        final steps =
            phase == FsrsPhase.learning ? learningSteps : relearningSteps;
        if (s == null || d == null) {
          s = _initialStability(g);
          d = _clampDifficulty(_initialDifficulty(g));
        } else if (sameDay) {
          s = _shortTermStability(s, g);
          d = _nextDifficulty(d, g);
        } else {
          s = longTermStability();
          d = _nextDifficulty(d, g);
        }
        final current = step ?? 0;
        if (steps.isEmpty || (current >= steps.length && g >= 2)) {
          phase = FsrsPhase.review;
          step = null;
          interval = days();
        } else {
          switch (g) {
            case 1:
              step = 0;
              interval = steps[0];
            case 2:
              step = current;
              if (current == 0 && steps.length == 1) {
                interval = steps[0] * 1.5;
              } else if (current == 0) {
                interval = Duration(
                    microseconds:
                        ((steps[0] + steps[1]).inMicroseconds / 2).round());
              } else {
                interval = steps[current];
              }
            case 3:
              if (current + 1 == steps.length) {
                phase = FsrsPhase.review;
                step = null;
                interval = days();
              } else {
                step = current + 1;
                interval = steps[current + 1];
              }
            default:
              phase = FsrsPhase.review;
              step = null;
              interval = days();
          }
        }
      case FsrsPhase.review:
        if (s == null || d == null) {
          throw const FormatException(
              'FSRS review state without stability or difficulty');
        }
        s = sameDay ? _shortTermStability(s, g) : longTermStability();
        d = _nextDifficulty(d, g);
        if (g == 1 && relearningSteps.isNotEmpty) {
          phase = FsrsPhase.relearning;
          step = 0;
          interval = relearningSteps[0];
        } else {
          interval = days();
        }
    }

    return SrsState(
      algorithm: id,
      repetitions: previous.repetitions + 1,
      easeFactor: 0.0,
      intervalDays: interval.inDays,
      nextReviewAt: at.add(interval),
      algorithmData: {
        'phase': phase.name,
        'step': step,
        'stability': s,
        'difficulty': d,
        'lastReview': at.toIso8601String(),
      },
    );
  }

  // --- FSRS-6 formulas -----------------------------------------------------

  double _clampStability(double s) => math.max(s, minStability);

  double _clampDifficulty(double d) =>
      math.min(math.max(d, minDifficulty), maxDifficulty);

  double _initialStability(int g) => _clampStability(_w[g - 1]);

  double _initialDifficulty(int g) =>
      _w[4] - math.exp(_w[5] * (g - 1)) + 1;

  double _nextDifficulty(double d, int g) {
    final delta = -(_w[6] * (g - 3));
    final damped = d + (10.0 - d) * delta / 9.0;
    return _clampDifficulty(
        _w[7] * _initialDifficulty(4) + (1 - _w[7]) * damped);
  }

  double _shortTermStability(double s, int g) {
    var increase =
        math.exp(_w[17] * (g - 3 + _w[18])) * math.pow(s, -_w[19]).toDouble();
    if (g >= 2) increase = math.max(increase, 1.0);
    return _clampStability(s * increase);
  }

  double _nextStability(double d, double s, double r, int g) {
    final double next;
    if (g == 1) {
      final longTerm = _w[11] *
          math.pow(d, -_w[12]) *
          (math.pow(s + 1, _w[13]) - 1) *
          math.exp((1 - r) * _w[14]);
      final shortTerm = s / math.exp(_w[17] * _w[18]);
      next = math.min(longTerm.toDouble(), shortTerm);
    } else {
      final hardPenalty = g == 2 ? _w[15] : 1.0;
      final easyBonus = g == 4 ? _w[16] : 1.0;
      next = s *
          (1 +
              math.exp(_w[8]) *
                  (11 - d) *
                  math.pow(s, -_w[9]) *
                  (math.exp((1 - r) * _w[10]) - 1) *
                  hardPenalty *
                  easyBonus);
    }
    return _clampStability(next);
  }

  int _nextIntervalDays(double s) {
    final raw =
        s / _factor * (math.pow(desiredRetention, 1 / _decay) - 1);
    final days = _roundHalfEven(raw);
    return math.min(math.max(days, 1), maximumIntervalDays);
  }

  // --- helpers ---------------------------------------------------------------

  /// Rounds half to even, as Python's `round` does.
  static int _roundHalfEven(double x) {
    final floor = x.floorToDouble();
    final diff = x - floor;
    if (diff > 0.5) return floor.toInt() + 1;
    if (diff < 0.5) return floor.toInt();
    final f = floor.toInt();
    return f.isEven ? f : f + 1;
  }

  /// Whole days of [d], rounded toward negative infinity, as Python's
  /// `timedelta.days`.
  static int _floorDays(Duration d) {
    const perDay = Duration.microsecondsPerDay;
    final us = d.inMicroseconds;
    return us >= 0 ? us ~/ perDay : -((-us + perDay - 1) ~/ perDay);
  }

  static void _validateParameters(List<double> p) {
    if (p.length != lowerBounds.length) {
      throw ArgumentError.value(p.length, 'parameters',
          'expected ${lowerBounds.length} parameters, got ${p.length}');
    }
    final bad = <String>[];
    for (var i = 0; i < p.length; i++) {
      if (!(p[i] >= lowerBounds[i] && p[i] <= upperBounds[i])) {
        bad.add('parameters[$i] = ${p[i]} is out of bounds '
            '[${lowerBounds[i]}, ${upperBounds[i]}]');
      }
    }
    if (bad.isNotEmpty) {
      throw ArgumentError.value(p, 'parameters', bad.join('; '));
    }
  }

  static void _validateSteps(List<Duration> steps, String name) {
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      if (s <= Duration.zero || s > maxStep) {
        throw ArgumentError.value(
            steps, name, 'step $i must be in (0, $maxStep]');
      }
      if (i > 0 && s < steps[i - 1]) {
        throw ArgumentError.value(
            steps, name, 'steps must be non-decreasing (step $i)');
      }
    }
  }
}

/// Typed view of the FSRS fields in [SrsState.algorithmData].
final class _FsrsCard {
  const _FsrsCard(
      this.phase, this.step, this.stability, this.difficulty, this.lastReview);

  final FsrsPhase phase;
  final int? step;
  final double? stability;
  final double? difficulty;
  final DateTime? lastReview;

  factory _FsrsCard.fromData(Map<String, Object?> data) {
    final phaseName = data['phase'];
    final step = data['step'];
    final s = data['stability'];
    final d = data['difficulty'];
    final last = data['lastReview'];
    final phase = FsrsPhase.values
        .where((p) => p.name == phaseName)
        .firstOrNull;
    if (phase == null ||
        (step != null && step is! int) ||
        (s != null && s is! num) ||
        (d != null && d is! num) ||
        (last != null && last is! String)) {
      throw FormatException('Invalid FSRS state data: $data');
    }
    final DateTime? lastReview;
    try {
      lastReview = last == null ? null : DateTime.parse(last as String).toUtc();
    } on FormatException {
      throw FormatException('Invalid FSRS lastReview: $last');
    }
    return _FsrsCard(phase, step as int?, (s as num?)?.toDouble(),
        (d as num?)?.toDouble(), lastReview);
  }
}
