import 'srs_algorithm.dart';

/// An [SrsAlgorithm] that schedules each card with the algorithm named by
/// the card's stored discriminator, so decks can mix algorithms.
///
/// New cards get [defaultAlgorithm]'s initial state. Each algorithm's id is
/// the discriminator of its `initial()` state. Scheduling a state whose
/// discriminator names no registered algorithm throws [ArgumentError], which
/// the flashcard service reports as a `ValidationError`.
class SrsDispatcher implements SrsAlgorithm {
  SrsDispatcher({
    required this.defaultAlgorithm,
    List<SrsAlgorithm> others = const [],
  }) : _byId = {
          for (final a in [...others, defaultAlgorithm]) a.initial().algorithm: a,
        };

  final SrsAlgorithm defaultAlgorithm;
  final Map<String, SrsAlgorithm> _byId;

  /// Discriminators this dispatcher can schedule.
  Iterable<String> get algorithmIds => _byId.keys;

  @override
  SrsState initial() => defaultAlgorithm.initial();

  @override
  SrsState schedule(SrsState previous, ReviewRating rating, DateTime now) {
    final algorithm = _byId[previous.algorithm];
    if (algorithm == null) {
      throw ArgumentError.value(previous.algorithm, 'previous.algorithm',
          'no registered SRS algorithm');
    }
    return algorithm.schedule(previous, rating, now);
  }
}
