import 'dart:convert';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

import '../vocabulary/vocabulary_service.dart' show IdGenerator, randomRecordId;

/// The Lookup_Context stored with a history entry (Requirement 8.6).
///
/// A plain snapshot so `learning_engine` does not depend on
/// `lexicon_interactive_text`. [kind] is the name of the originating content
/// kind (for example `definition` or `example`).
final class HistoryLookupContext {
  const HistoryLookupContext({
    required this.token,
    required this.surroundingText,
    required this.sourceLanguage,
    required this.kind,
  });

  factory HistoryLookupContext.fromJson(Map<String, Object?> json) =>
      HistoryLookupContext(
        token: json['token'] as String,
        surroundingText: json['surroundingText'] as String,
        sourceLanguage: LanguageCode(json['sourceLanguage'] as String),
        kind: json['kind'] as String,
      );

  final String token;
  final String surroundingText;
  final LanguageCode sourceLanguage;
  final String kind;

  Map<String, Object?> toJson() => {
        'token': token,
        'surroundingText': surroundingText,
        'sourceLanguage': sourceLanguage.tag,
        'kind': kind,
      };

  @override
  bool operator ==(Object other) =>
      other is HistoryLookupContext &&
      other.token == token &&
      other.surroundingText == surroundingText &&
      other.sourceLanguage == sourceLanguage &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(token, surroundingText, sourceLanguage, kind);
}

/// One Lookup_History entry (Requirement 8.6).
final class LookupHistoryEntry {
  const LookupHistoryEntry({
    required this.id,
    required this.wordSenseId,
    required this.queryText,
    required this.context,
    required this.lookedUpAt,
  });

  final StableId id;

  /// Stable_Identifier of the looked-up WordSense.
  final StableId wordSenseId;
  final String queryText;
  final HistoryLookupContext context;
  final DateTime lookedUpAt;
}

/// Lookup history stored only in the User_Database (Requirements 8.1-8.6).
class LookupHistoryService {
  LookupHistoryService({
    required this.db,
    DateTime Function()? clock,
    IdGenerator? idGenerator,
  })  : clock = clock ?? DateTime.now,
        newId = idGenerator ?? randomRecordId;

  /// Preference key (in `user_preferences`) holding the recording flag.
  static const recordingPreferenceKey = 'lookup_history.recording_enabled';

  final UserDatabase db;
  final DateTime Function() clock;
  final IdGenerator newId;

  /// Whether completed lookups are recorded. Defaults to true.
  Future<bool> isLookupHistoryEnabled() async {
    final row = await (db.select(db.userPreferences)
          ..where((t) => t.key.equals(recordingPreferenceKey)))
        .getSingleOrNull();
    if (row == null) return true;
    return jsonDecode(row.valueJson) != false;
  }

  /// Enables or disables recording (Requirement 8.5). Existing entries are
  /// kept.
  Future<void> setLookupHistoryEnabled(bool enabled) async {
    final now = clock();
    final value = jsonEncode(enabled);
    await db.transaction(() async {
      final row = await (db.select(db.userPreferences)
            ..where((t) => t.key.equals(recordingPreferenceKey)))
          .getSingleOrNull();
      if (row == null) {
        await db.into(db.userPreferences).insert(
            UserPreferencesCompanion.insert(
                id: newId(),
                key: recordingPreferenceKey,
                valueJson: value,
                lastModified: now));
      } else {
        await (db.update(db.userPreferences)
              ..where((t) => t.id.equals(row.id)))
            .write(UserPreferencesCompanion(
                valueJson: Value(value), lastModified: Value(now)));
      }
    });
  }

  /// Appends an entry for a completed lookup of [wordSenseId]. Returns null
  /// without writing when recording is disabled (Requirements 8.1, 8.5).
  Future<LookupHistoryEntry?> recordLookup({
    required StableId wordSenseId,
    required String queryText,
    required HistoryLookupContext context,
  }) async {
    if (!await isLookupHistoryEnabled()) return null;
    final now = clock();
    final id = newId();
    await db.into(db.lookupHistoryEntries).insert(
        LookupHistoryEntriesCompanion.insert(
            id: id,
            wordSenseStableId: wordSenseId.value,
            queryText: queryText,
            lookupContextJson: jsonEncode(context.toJson()),
            lookedUpAt: now,
            lastModified: now));
    return LookupHistoryEntry(
        id: StableId(id),
        wordSenseId: wordSenseId,
        queryText: queryText,
        context: context,
        lookedUpAt: now);
  }

  /// All entries, newest first (Requirement 8.2). Entries with equal
  /// timestamps are ordered most recently inserted first.
  Future<List<LookupHistoryEntry>> getLookupHistory() async {
    // Without an ORDER BY, SQLite returns rows in insertion (rowid) order.
    final rows = (await db.select(db.lookupHistoryEntries).get()).reversed
        .toList(growable: false);
    final indexed = [for (var i = 0; i < rows.length; i++) (i, rows[i])];
    indexed.sort((a, b) {
      final c = b.$2.lookedUpAt.compareTo(a.$2.lookedUpAt);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return [
      for (final (_, r) in indexed)
        LookupHistoryEntry(
          id: StableId(r.id),
          wordSenseId: StableId(r.wordSenseStableId),
          queryText: r.queryText,
          context: HistoryLookupContext.fromJson(
              (jsonDecode(r.lookupContextJson) as Map).cast<String, Object?>()),
          lookedUpAt: r.lookedUpAt,
        )
    ];
  }

  /// Deletes exactly one entry (Requirement 8.3). [NotFoundError] if absent.
  Future<Result<void, LkpError>> deleteLookupHistoryEntry(
      StableId entryId) async {
    final n = await (db.delete(db.lookupHistoryEntries)
          ..where((t) => t.id.equals(entryId.value)))
        .go();
    if (n == 0) {
      return const Result.failure(NotFoundError('History entry not found.'));
    }
    return const Result.success(null);
  }

  /// Removes every entry (Requirement 8.4).
  Future<void> clearLookupHistory() async {
    await db.delete(db.lookupHistoryEntries).go();
  }
}
