import 'package:lexicon_core/lexicon_core.dart';

import '../srs/srs_algorithm.dart';

/// A flashcard created from a saved WordSense (Requirement 13.1).
final class Flashcard {
  const Flashcard({
    required this.id,
    required this.savedItemId,
    required this.front,
    required this.back,
    required this.state,
    required this.nextReviewTime,
  });

  final StableId id;
  final StableId savedItemId;

  /// Headword of the WordSense.
  final String front;

  /// Definition of the WordSense.
  final String back;

  /// Scheduling state owned by the injected `SrsAlgorithm`.
  final SrsState state;

  /// The card is due when this is not later than the current time.
  final DateTime nextReviewTime;
}

/// Explicit review session state (Requirement 13.9).
enum ReviewSessionState { started, ended }

/// A started review session with the cards that were due at its start
/// (Requirement 13.7).
final class ReviewSession {
  const ReviewSession({
    required this.id,
    required this.state,
    required this.startedAt,
    required this.dueCards,
  });

  final StableId id;
  final ReviewSessionState state;
  final DateTime startedAt;
  final List<Flashcard> dueCards;
}

/// Result of submitting one review (Requirements 13.3, 13.8).
final class ReviewOutcome {
  const ReviewOutcome({
    required this.flashcard,
    required this.reviewHistoryId,
  });

  /// The flashcard with its new state and next review time.
  final Flashcard flashcard;
  final StableId reviewHistoryId;
}
