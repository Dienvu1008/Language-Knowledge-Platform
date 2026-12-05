import 'dart:typed_data';

import 'package:lexicon_core/lexicon_core.dart';

import 'backup/backup_service.dart';
import 'flashcards/flashcard_service.dart';
import 'history/history_service.dart';
import 'learning_engine.dart';
import 'srs/srs_algorithm.dart';

/// Default [LearningEngine] over the User_Database. Saved-vocabulary behavior
/// comes from `VocabularyService`, flashcards and review from
/// [FlashcardService]; later tasks add history and backup to this class.
class DefaultLearningEngine extends FlashcardService
    implements LearningEngine {
  DefaultLearningEngine({
    required super.db,
    required super.senses,
    required super.lexemes,
    required SrsAlgorithm srsAlgorithm,
    super.clock,
    super.idGenerator,
  }) : super(srs: srsAlgorithm);

  late final BackupService _backup = BackupService(db: db);

  late final LookupHistoryService _history =
      LookupHistoryService(db: db, clock: clock, idGenerator: newId);

  @override
  Future<LookupHistoryEntry?> recordLookup({
    required StableId wordSenseId,
    required String queryText,
    required HistoryLookupContext context,
  }) =>
      _history.recordLookup(
          wordSenseId: wordSenseId, queryText: queryText, context: context);

  @override
  Future<List<LookupHistoryEntry>> getLookupHistory() =>
      _history.getLookupHistory();

  @override
  Future<Result<void, LkpError>> deleteLookupHistoryEntry(StableId entryId) =>
      _history.deleteLookupHistoryEntry(entryId);

  @override
  Future<void> clearLookupHistory() => _history.clearLookupHistory();

  @override
  Future<bool> isLookupHistoryEnabled() => _history.isLookupHistoryEnabled();

  @override
  Future<void> setLookupHistoryEnabled(bool enabled) =>
      _history.setLookupHistoryEnabled(enabled);

  @override
  Future<Uint8List> exportBackup() => _backup.exportBackup();

  @override
  Future<Result<void, LkpError>> restoreBackup(Uint8List data) =>
      _backup.restoreBackup(data);
}
