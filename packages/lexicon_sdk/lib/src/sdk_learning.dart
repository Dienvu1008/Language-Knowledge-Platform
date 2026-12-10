import 'dart:typed_data';

import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';

import 'capability.dart';

/// Learning operations as exposed by the SDK. Every method returns a
/// [Result]; when no learning engine is registered each returns
/// [CapabilityUnavailableError]. Exceptions never reach the caller.
final class SdkLearning {
  SdkLearning(this._engine, this._logger);

  final LearningEngine? _engine;
  final LkpLogger _logger;

  static const _cap = SdkCapability.learning;

  Future<Result<T, LkpError>> _r<T>(
      Future<Result<T, LkpError>> Function(LearningEngine e) op) {
    final e = _engine;
    if (e == null) return Future.value(unavailable<T>(_cap));
    return guardResult<T>(_logger, _cap, () => op(e));
  }

  Future<Result<T, LkpError>> _v<T>(Future<T> Function(LearningEngine e) op) {
    final e = _engine;
    if (e == null) return Future.value(unavailable<T>(_cap));
    return guardValue<T>(_logger, _cap, () => op(e));
  }

  Future<Result<SavedVocabularyItem, LkpError>> saveWordSense(StableId id) =>
      _r((e) => e.saveWordSense(id));
  Future<Result<SavedVocabularyItem, LkpError>> getSavedItem(StableId id) =>
      _r((e) => e.getSavedItem(id));
  Future<Result<List<SavedVocabularyItem>, LkpError>> listSavedItems() =>
      _v((e) => e.listSavedItems());
  Future<Result<void, LkpError>> removeSavedItem(StableId id) =>
      _r((e) => e.removeSavedItem(id));

  Future<Result<Collection, LkpError>> createCollection(String name) =>
      _r((e) => e.createCollection(name));
  Future<Result<Collection, LkpError>> renameCollection(
          StableId id, String name) =>
      _r((e) => e.renameCollection(id, name));
  Future<Result<void, LkpError>> deleteCollection(StableId id) =>
      _r((e) => e.deleteCollection(id));
  Future<Result<List<Collection>, LkpError>> listCollections() =>
      _v((e) => e.listCollections());
  Future<Result<void, LkpError>> addToCollection(
          StableId savedItemId, StableId collectionId) =>
      _r((e) => e.addToCollection(savedItemId, collectionId));
  Future<Result<void, LkpError>> removeFromCollection(
          StableId savedItemId, StableId collectionId) =>
      _r((e) => e.removeFromCollection(savedItemId, collectionId));
  Future<Result<List<SavedVocabularyItem>, LkpError>> getCollectionItems(
          StableId collectionId) =>
      _r((e) => e.getCollectionItems(collectionId));
  Future<Result<List<Collection>, LkpError>> getCollectionsOfItem(
          StableId savedItemId) =>
      _r((e) => e.getCollectionsOfItem(savedItemId));

  Future<Result<void, LkpError>> addTag(StableId savedItemId, String tag) =>
      _r((e) => e.addTag(savedItemId, tag));
  Future<Result<void, LkpError>> removeTag(StableId savedItemId, String tag) =>
      _r((e) => e.removeTag(savedItemId, tag));
  Future<Result<void, LkpError>> setNote(StableId savedItemId, String text) =>
      _r((e) => e.setNote(savedItemId, text));

  Future<Result<Flashcard, LkpError>> enableFlashcard(StableId savedItemId) =>
      _r((e) => e.enableFlashcard(savedItemId));
  Future<Result<Flashcard, LkpError>> getFlashcard(StableId savedItemId) =>
      _r((e) => e.getFlashcard(savedItemId));
  Future<Result<List<Flashcard>, LkpError>> getDueFlashcards(DateTime now) =>
      _v((e) => e.getDueFlashcards(now));
  Future<Result<ReviewSession, LkpError>> startReviewSession(DateTime now) =>
      _v((e) => e.startReviewSession(now));
  Future<Result<ReviewSessionState, LkpError>> getReviewSessionState(
          StableId sessionId) =>
      _r((e) => e.getReviewSessionState(sessionId));
  Future<Result<ReviewOutcome, LkpError>> submitReview(
          StableId flashcardId, ReviewRating rating, DateTime now) =>
      _r((e) => e.submitReview(flashcardId, rating, now));

  /// Converts a flashcard to FSRS by replaying its review history (PM-6).
  /// [fsrs] defaults to FSRS with default parameters.
  Future<Result<Flashcard, LkpError>> rescheduleFromHistory(
          StableId flashcardId,
          {FsrsAlgorithm? fsrs}) =>
      _r((e) => e.rescheduleFromHistory(flashcardId, fsrs ?? FsrsAlgorithm()));

  Future<Result<Uint8List, LkpError>> exportBackup() =>
      _v((e) => e.exportBackup());
  Future<Result<void, LkpError>> restoreBackup(Uint8List data) =>
      _r((e) => e.restoreBackup(data));

  Future<Result<LookupHistoryEntry?, LkpError>> recordLookup({
    required StableId wordSenseId,
    required String queryText,
    required HistoryLookupContext context,
  }) =>
      _v((e) => e.recordLookup(
          wordSenseId: wordSenseId, queryText: queryText, context: context));
  Future<Result<List<LookupHistoryEntry>, LkpError>> getLookupHistory() =>
      _v((e) => e.getLookupHistory());
  Future<Result<void, LkpError>> deleteLookupHistoryEntry(StableId id) =>
      _r((e) => e.deleteLookupHistoryEntry(id));
  Future<Result<void, LkpError>> clearLookupHistory() =>
      _v((e) => e.clearLookupHistory());
  Future<Result<bool, LkpError>> isLookupHistoryEnabled() =>
      _v((e) => e.isLookupHistoryEnabled());
  Future<Result<void, LkpError>> setLookupHistoryEnabled(bool enabled) =>
      _v((e) => e.setLookupHistoryEnabled(enabled));
}
