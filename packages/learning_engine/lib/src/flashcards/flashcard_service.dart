import 'dart:convert';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

import '../srs/fsrs_algorithm.dart';
import '../srs/srs_algorithm.dart';
import '../vocabulary/vocabulary_service.dart';
import 'flashcard_models.dart';

/// Flashcards and review sessions over the User_Database.
///
/// Scheduling is delegated to the injected [SrsAlgorithm]; the current time
/// is always passed in, never read inside the algorithm (Requirement 13.5).
class FlashcardService extends VocabularyService {
  FlashcardService({
    required super.db,
    required super.senses,
    required super.lexemes,
    required this.srs,
    super.clock,
    super.idGenerator,
  });

  final SrsAlgorithm srs;

  /// Enables flashcards for a saved item. Front is the headword and back is
  /// the definition of its WordSense, taken from the item's snapshot
  /// (Requirement 13.1). Idempotent; the new card is due immediately.
  Future<Result<Flashcard, LkpError>> enableFlashcard(
      StableId savedItemId) async {
    final item = await (db.select(db.savedVocabularyItems)
          ..where((t) => t.id.equals(savedItemId.value)))
        .getSingleOrNull();
    if (item == null) {
      return const Result.failure(NotFoundError('Saved item not found.'));
    }
    final existing = await _cardRowBySavedItem(savedItemId.value);
    if (existing != null) return _toCard(existing);

    final now = clock();
    final state = srs.initial();
    await db.into(db.flashcards).insert(FlashcardsCompanion.insert(
        id: newId(),
        savedItemId: item.id,
        front: item.headwordSnapshot,
        back: item.definitionSnapshot,
        algorithmStateJson: jsonEncode(state.toJson()),
        nextReviewTime: now,
        lastModified: now));
    return _toCard(await _cardRowBySavedItem(item.id));
  }

  /// The flashcard of [savedItemId], or [NotFoundError] when none is enabled.
  Future<Result<Flashcard, LkpError>> getFlashcard(StableId savedItemId) async {
    final row = await _cardRowBySavedItem(savedItemId.value);
    if (row == null) {
      return const Result.failure(NotFoundError('Flashcard not found.'));
    }
    return _toCard(row);
  }

  /// Flashcards whose next review time is not later than [now], earliest
  /// first (Requirement 13.4).
  Future<List<Flashcard>> getDueFlashcards(DateTime now) async {
    final rows = await (db.select(db.flashcards)
          ..where((t) => t.nextReviewTime.isSmallerOrEqualValue(now))
          ..orderBy([
            (t) => OrderingTerm.asc(t.nextReviewTime),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    final cards = <Flashcard>[];
    for (final row in rows) {
      final card = _toCard(row);
      if (card.isSuccess) cards.add(card.valueOrNull!);
    }
    return cards;
  }

  /// Starts a review session at [now]: persists it with state `started` and
  /// returns the due flashcards (Requirements 13.7, 13.9).
  Future<ReviewSession> startReviewSession(DateTime now) async {
    final due = await getDueFlashcards(now);
    final id = newId();
    await db.into(db.reviewSessions).insert(ReviewSessionsCompanion.insert(
        id: id, startedAt: now, lastModified: now));
    return ReviewSession(
        id: StableId(id),
        state: ReviewSessionState.started,
        startedAt: now,
        dueCards: due);
  }

  /// State of a stored review session, or [NotFoundError].
  Future<Result<ReviewSessionState, LkpError>> getReviewSessionState(
      StableId sessionId) async {
    final row = await (db.select(db.reviewSessions)
          ..where((t) => t.id.equals(sessionId.value)))
        .getSingleOrNull();
    if (row == null) {
      return const Result.failure(NotFoundError('Review session not found.'));
    }
    return Result.success(row.state == 'ended'
        ? ReviewSessionState.ended
        : ReviewSessionState.started);
  }

  /// Applies [rating] at [now]: stores the new state and next review time
  /// and appends a review history row (Requirements 13.3, 13.8).
  Future<Result<ReviewOutcome, LkpError>> submitReview(
      StableId flashcardId, ReviewRating rating, DateTime now) async {
    final row = await (db.select(db.flashcards)
          ..where((t) => t.id.equals(flashcardId.value)))
        .getSingleOrNull();
    if (row == null) {
      return const Result.failure(NotFoundError('Flashcard not found.'));
    }
    final SrsState previous;
    final SrsState next;
    try {
      previous = SrsState.fromJson(
          (jsonDecode(row.algorithmStateJson) as Map).cast<String, Object?>());
      next = srs.schedule(previous, rating, now);
    } on FormatException {
      return const Result.failure(
          ValidationError('Flashcard state is unreadable.'));
    } on ArgumentError {
      return const Result.failure(ValidationError(
          'Flashcard state belongs to a different algorithm.'));
    }
    final due = next.nextReviewAt!;
    final historyId = newId();
    await db.transaction(() async {
      await (db.update(db.flashcards)
            ..where((t) => t.id.equals(flashcardId.value)))
          .write(FlashcardsCompanion(
              algorithmStateJson: Value(jsonEncode(next.toJson())),
              nextReviewTime: Value(due),
              lastModified: Value(now)));
      await db.into(db.reviewHistory).insert(ReviewHistoryCompanion.insert(
          id: historyId,
          flashcardId: flashcardId.value,
          rating: rating.value,
          reviewedAt: now,
          previousNextReviewTime: row.nextReviewTime,
          newNextReviewTime: due,
          lastModified: now));
    });
    return Result.success(ReviewOutcome(
        flashcard: _toCard(await _cardRowBySavedItem(row.savedItemId))
            .valueOrNull!,
        reviewHistoryId: StableId(historyId)));
  }

  /// Converts a flashcard to [fsrs] by replaying its review history, oldest
  /// first, from `fsrs.initial()` (PM-6 Requirement 5.5). Writes the final
  /// state and next review time in one transaction, and nothing when any
  /// row fails to replay. Adds no review history. A card without history
  /// gets the initial FSRS state and stays due at its current time.
  Future<Result<Flashcard, LkpError>> rescheduleFromHistory(
      StableId flashcardId, FsrsAlgorithm fsrs) async {
    final row = await (db.select(db.flashcards)
          ..where((t) => t.id.equals(flashcardId.value)))
        .getSingleOrNull();
    if (row == null) {
      return const Result.failure(NotFoundError('Flashcard not found.'));
    }
    final history = await (db.select(db.reviewHistory)
          ..where((t) => t.flashcardId.equals(flashcardId.value))
          ..orderBy([
            (t) => OrderingTerm.asc(t.reviewedAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    var state = fsrs.initial();
    try {
      for (final h in history) {
        state =
            fsrs.schedule(state, ReviewRating.fromValue(h.rating), h.reviewedAt);
      }
    } on ArgumentError {
      return const Result.failure(
          ValidationError('Review history cannot be replayed.'));
    } on FormatException {
      return const Result.failure(
          ValidationError('Review history cannot be replayed.'));
    }
    final due = state.nextReviewAt ?? row.nextReviewTime;
    final now = clock();
    await db.transaction(() async {
      await (db.update(db.flashcards)
            ..where((t) => t.id.equals(flashcardId.value)))
          .write(FlashcardsCompanion(
              algorithmStateJson: Value(jsonEncode(state.toJson())),
              nextReviewTime: Value(due),
              lastModified: Value(now)));
    });
    return _toCard(await _cardRowBySavedItem(row.savedItemId));
  }

  Future<dynamic> _cardRowBySavedItem(String savedItemId) =>
      (db.select(db.flashcards)..where((t) => t.savedItemId.equals(savedItemId)))
          .getSingleOrNull();

  Result<Flashcard, LkpError> _toCard(dynamic row) {
    try {
      final state = SrsState.fromJson(
          (jsonDecode(row.algorithmStateJson as String) as Map)
              .cast<String, Object?>());
      return Result.success(Flashcard(
          id: StableId(row.id as String),
          savedItemId: StableId(row.savedItemId as String),
          front: row.front as String,
          back: row.back as String,
          state: state,
          nextReviewTime: row.nextReviewTime as DateTime));
    } on FormatException {
      return const Result.failure(
          ValidationError('Flashcard state is unreadable.'));
    }
  }
}
