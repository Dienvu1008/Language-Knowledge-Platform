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
