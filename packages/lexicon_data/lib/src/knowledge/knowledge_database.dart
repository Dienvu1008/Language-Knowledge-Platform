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

  /// Knowledge_Database schema version. Bump only when this schema changes;
  /// unrelated to the User_Database version.
  static const int knowledgeSchemaVersion = 1;

  @override
  int get schemaVersion => knowledgeSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        // Releases are replaced wholesale, never migrated in place.
      );
}
