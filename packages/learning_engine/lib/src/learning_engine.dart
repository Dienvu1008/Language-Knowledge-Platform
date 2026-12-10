import 'dart:typed_data';

import 'package:lexicon_core/lexicon_core.dart';

import 'flashcards/flashcard_models.dart';
import 'history/history_service.dart';
import 'srs/fsrs_algorithm.dart';
import 'srs/srs_algorithm.dart';
import 'vocabulary/vocabulary_models.dart';

/// Learning operations of the platform.
///
/// This interface currently holds the saved-vocabulary operations
/// (Requirement 12). Flashcards, review sessions, lookup history, and backup
/// are added by later tasks.
///
/// Expected failures are returned as [Result] values (Requirement 18.10).
abstract interface class LearningEngine {
  /// Saves [wordSenseId], or returns the existing item when already saved
  /// (Requirements 12.1-12.3, 12.8). [NotFoundError] when the sense or its
  /// lexeme cannot be resolved.
  Future<Result<SavedVocabularyItem, LkpError>> saveWordSense(
      StableId wordSenseId);

  Future<Result<SavedVocabularyItem, LkpError>> getSavedItem(
      StableId savedItemId);

  /// All saved items, oldest first.
  Future<List<SavedVocabularyItem>> listSavedItems();

  /// Removes the item with its collection memberships, tags, note, and
  /// flashcard (Requirements 12.9, 12.13).
  Future<Result<void, LkpError>> removeSavedItem(StableId savedItemId);

  Future<Result<Collection, LkpError>> createCollection(String name);
  Future<Result<Collection, LkpError>> renameCollection(
      StableId collectionId, String name);

  /// Deletes the collection and its memberships; saved items are kept
  /// (Requirement 12.6).
  Future<Result<void, LkpError>> deleteCollection(StableId collectionId);

  Future<List<Collection>> listCollections();

  /// Idempotent.
  Future<Result<void, LkpError>> addToCollection(
      StableId savedItemId, StableId collectionId);
  Future<Result<void, LkpError>> removeFromCollection(
      StableId savedItemId, StableId collectionId);

  /// Saved items in [collectionId], oldest first.
  Future<Result<List<SavedVocabularyItem>, LkpError>> getCollectionItems(
      StableId collectionId);

  /// Collections that contain [savedItemId].
  Future<Result<List<Collection>, LkpError>> getCollectionsOfItem(
      StableId savedItemId);

  /// Adds a trimmed tag; idempotent.
  Future<Result<void, LkpError>> addTag(StableId savedItemId, String tag);
  Future<Result<void, LkpError>> removeTag(StableId savedItemId, String tag);

  /// Sets the note; an empty or whitespace-only [text] clears it.
  Future<Result<void, LkpError>> setNote(StableId savedItemId, String text);

  /// Creates the flashcard of a saved item from its WordSense (Requirement
  /// 13.1). Idempotent; the card is due immediately.
  Future<Result<Flashcard, LkpError>> enableFlashcard(StableId savedItemId);

  Future<Result<Flashcard, LkpError>> getFlashcard(StableId savedItemId);

  /// Flashcards with next review time not later than [now] (Requirement 13.4).
  Future<List<Flashcard>> getDueFlashcards(DateTime now);

  /// Persists a review session in state `started` and returns the due
  /// flashcards (Requirements 13.7, 13.9).
  Future<ReviewSession> startReviewSession(DateTime now);

  Future<Result<ReviewSessionState, LkpError>> getReviewSessionState(
      StableId sessionId);

  /// Stores the new state, next review time, and a review history row
  /// (Requirements 13.3, 13.8).
  Future<Result<ReviewOutcome, LkpError>> submitReview(
      StableId flashcardId, ReviewRating rating, DateTime now);

  /// Converts a flashcard to [fsrs] by replaying its stored review history.
  /// Writes nothing when the replay fails; adds no review history (PM-6).
  Future<Result<Flashcard, LkpError>> rescheduleFromHistory(
      StableId flashcardId, FsrsAlgorithm fsrs);

  /// Exports the User_Database as a single backup file image (Requirement
  /// 12.10).
  Future<Uint8List> exportBackup();

  /// Restores [data] produced by [exportBackup]. Older backups are migrated;
  /// newer-than-supported or corrupt backups fail with a [Result] failure and
  /// leave the current content untouched (Requirements 12.10, 12.11).
  Future<Result<void, LkpError>> restoreBackup(Uint8List data);

  /// Appends a history entry for a completed lookup; null when recording is
  /// disabled (Requirements 8.1, 8.5).
  Future<LookupHistoryEntry?> recordLookup({
    required StableId wordSenseId,
    required String queryText,
    required HistoryLookupContext context,
  });

  /// History entries, newest first (Requirement 8.2).
  Future<List<LookupHistoryEntry>> getLookupHistory();

  /// Deletes one entry (Requirement 8.3).
  Future<Result<void, LkpError>> deleteLookupHistoryEntry(StableId entryId);

  /// Deletes all entries (Requirement 8.4).
  Future<void> clearLookupHistory();

  Future<bool> isLookupHistoryEnabled();

  /// Enables or disables history recording (Requirement 8.5).
  Future<void> setLookupHistoryEnabled(bool enabled);
}
