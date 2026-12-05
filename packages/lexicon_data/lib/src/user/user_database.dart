import 'package:drift/drift.dart';

import 'user_database_migrator.dart';

part 'user_database.g.dart';

/// Read-write User_Database, generated from `user_schema.drift`.
///
/// Open it through [UserDatabaseMigrator.open] so pending migrations run
/// before any request is served.
@DriftDatabase(include: {'user_schema.drift'})
class UserDatabase extends _$UserDatabase {
  UserDatabase(super.e, {UserDatabaseMigrator? migrator})
      : migrator = migrator ?? UserDatabaseMigrator();

  /// Current User_Database schema version.
  static const int currentSchemaVersion = 1;

  final UserDatabaseMigrator migrator;

  @override
  int get schemaVersion => migrator.targetVersion;

  @override
  MigrationStrategy get migration => migrator.strategy(this);
}
