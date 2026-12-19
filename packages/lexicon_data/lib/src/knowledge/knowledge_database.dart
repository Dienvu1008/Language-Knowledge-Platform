import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

part 'knowledge_database.g.dart';

/// Drift database for the shared, read-only Knowledge_Database.
///
/// Its schema version is independent of the User_Database schema version
/// (Requirement 3.3). The file is produced by the import pipeline, so this
/// class never creates or migrates tables.
@DriftDatabase(include: {'knowledge_schema.drift'})
class KnowledgeDatabase extends _$KnowledgeDatabase {
  KnowledgeDatabase(super.e);

  /// Opens an existing Knowledge_Database file in read-only mode
  /// (Requirement 3.2). Fails if the file does not exist.
  factory KnowledgeDatabase.openReadOnly(File file) =>
      KnowledgeDatabase(NativeDatabase.opened(
        sqlite3.open(file.path, mode: OpenMode.readOnly),
      ));

  /// Opens an in-memory database with the schema created. For tests and the
  /// import pipeline, which builds a fresh release file.
  factory KnowledgeDatabase.inMemory() =>
      KnowledgeDatabase(NativeDatabase.memory());

  /// Drift schema version, stored as the file's `user_version`. It stays 1
  /// while format changes are additive, so Drift opens every release
  /// read-only without attempting a migration (PM-1 decision D5). Unrelated
  /// to the User_Database version.
  static const int knowledgeSchemaVersion = 1;

  /// Release format version, recorded in the manifest as `formatVersion`.
  /// 2 adds `example_link` and `example_translation` (PM-1). 3 adds
  /// `pack_info` (language packs). Readers detect optional tables by name
  /// with [hasTable], not by this number.
  static const int formatVersion = 3;

  /// Format version of a pack written by the splitter. 4 adds
  /// `source_attribution`: an attribution text shared by every source record
  /// of a source, version, license and language is stored there once, and
  /// those records hold an empty `attribution_text`
  /// (vocabulary-selection D9). 5 adds `word_frequency`: the Zipf value of
  /// each Word and Traditional spelling of a segmented language, for the
  /// Chinese segmenter at read time (chinese-language D5); only packs of a
  /// language with frequencies have it. Releases stay at [formatVersion].
  static const int packFormatVersion = 5;

  /// Format version of an audio pack (pm-2-audio D8): 6 adds `audio_clip`
  /// with the MP3 bytes of each recording; its license and credit are in
  /// `media_asset`. Dictionary packs stay at [packFormatVersion].
  static const int audioPackFormatVersion = 6;

  /// Format version of a media pack (media design M6): 7 adds `media_data`
  /// with the bytes of each artwork and `illustration` linking Lexemes to
  /// it; license and credit are in `media_asset`. Dictionary packs stay at
  /// [packFormatVersion], audio packs at [audioPackFormatVersion].
  static const int mediaPackFormatVersion = 7;

  /// Whether the opened file contains [table] (for example a format 2
  /// table in a format 1 release).
  Future<bool> hasTable(String table) async =>
      (await customSelect(
              "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
              variables: [Variable.withString(table)])
          .get())
          .isNotEmpty;

  @override
  int get schemaVersion => knowledgeSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        // Releases are replaced wholesale, never migrated in place.
      );
}
