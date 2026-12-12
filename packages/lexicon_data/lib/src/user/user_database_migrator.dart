import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'user_database.dart';

/// One upgrade from schema version [from] to [to] (always `from + 1`).
class UserMigrationStep {
  const UserMigrationStep({
    required this.from,
    required this.to,
    required this.run,
  });

  final int from;
  final int to;

  /// Applies the step. Runs inside the migrator's single transaction, so it
  /// must not open its own transaction.
  final Future<void> Function(Migrator m) run;
}

/// The User_Database upgrades shipped with the platform, one per version.
final List<UserMigrationStep> userMigrationSteps = List.unmodifiable([
  // 2: private user dictionary (user-dictionary Requirement 6.2). Only adds
  // tables, so every existing row stays as it is.
  UserMigrationStep(
    from: 1,
    to: 2,
    run: (m) async {
      final db = m.database as UserDatabase;
      for (final table in <TableInfo<Table, dynamic>>[
        db.userEntry,
        db.userSense,
        db.userTranslation,
        db.userExample,
      ]) {
        await m.createTable(table);
      }
      for (final index in [
        db.idxUserEntryLemma,
        db.idxUserEntryFolded,
        db.idxUserSenseLexeme,
        db.idxUserTranslationSense,
        db.idxUserExampleSense,
      ]) {
        await m.createIndex(index);
      }
    },
  ),
]);

/// Applies ordered, versioned User_Database migrations (Requirements 3.4-3.6).
///
/// All pending steps, and the `user_version` bump, run in one transaction.
/// If any step throws, the transaction rolls back and the file keeps its prior
/// contents. [open] runs the migrations before returning the database, so no
/// request is served against an outdated schema.
class UserDatabaseMigrator {
  /// [steps] defaults to [userMigrationSteps], the platform's own upgrades.
  UserDatabaseMigrator({
    this.targetVersion = UserDatabase.currentSchemaVersion,
    List<UserMigrationStep>? steps,
  }) : steps = List.unmodifiable(
          <UserMigrationStep>[...steps ?? userMigrationSteps]
            ..sort((a, b) => a.from.compareTo(b.from)),
        );

  /// Schema version this migrator upgrades to.
  final int targetVersion;

  /// Upgrade steps, ordered by [UserMigrationStep.from].
  final List<UserMigrationStep> steps;

  /// The step-by-step upgrade callback: runs one step per version, in order.
  Future<void> _upgrade(
      GeneratedDatabase db, Migrator m, int from, int to) async {
    final plan = _plan(from, to);
    await db.transaction(() async {
      for (final step in plan) {
        await step.run(m);
      }
      await db.customStatement('PRAGMA user_version = $to');
    });
  }

  /// Returns the contiguous steps from [from] to [to], or throws
  /// [StateError] when a version is missing.
  List<UserMigrationStep> _plan(int from, int to) {
    final plan = <UserMigrationStep>[];
    var version = from;
    while (version < to) {
      final matches = steps.where((s) => s.from == version).toList();
      if (matches.length != 1 || matches.single.to != version + 1) {
        throw StateError('No unique migration step from version $version.');
      }
      plan.add(matches.single);
      version++;
    }
    return plan;
  }

  /// The [MigrationStrategy] for [db]; used by [UserDatabase.migration].
  MigrationStrategy strategy(GeneratedDatabase db) => MigrationStrategy(
        onCreate: (m) => db.transaction(() async {
          await m.createAll();
          await db.customStatement('PRAGMA user_version = $targetVersion');
        }),
        onUpgrade: (m, from, to) => _upgrade(db, m, from, to),
        beforeOpen: (details) async {
          await db.customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// Opens the User_Database at [file], applying any pending migrations first.
  ///
  /// On failure the file is left unchanged (a file created by this call is
  /// removed) and a [MigrationFailedError] is returned.
  Future<Result<UserDatabase, MigrationFailedError>> open(File file) async {
    final existed = file.existsSync();
    if (existed) {
      final version = _readVersion(file);
      if (version == null) {
        return const Result.failure(
            MigrationFailedError('Could not read the database version.'));
      }
      if (version > targetVersion) {
        return Result.failure(MigrationFailedError(
            'Database version $version is newer than supported '
            'version $targetVersion.'));
      }
    }

    final db = UserDatabase(NativeDatabase(file), migrator: this);
    try {
      // Force the open, which runs create/upgrade before any request.
      await db.customSelect('SELECT 1').get();
      return Result.success(db);
    } catch (e) {
      try {
        await db.close();
      } catch (_) {}
      if (!existed) _deleteFiles(file);
      return Result.failure(MigrationFailedError(
          'User database migration failed (${e.runtimeType}).'));
    }
  }

  int? _readVersion(File file) {
    sqlite.Database? raw;
    try {
      raw = sqlite.sqlite3.open(file.path, mode: sqlite.OpenMode.readOnly);
      return raw.select('PRAGMA user_version').first.values.first as int;
    } catch (_) {
      return null;
    } finally {
      raw?.dispose();
    }
  }

  void _deleteFiles(File file) {
    for (final suffix in ['', '-journal', '-wal', '-shm']) {
      final f = File('${file.path}$suffix');
      if (f.existsSync()) f.deleteSync();
    }
  }
}
