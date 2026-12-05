import 'dart:io';
import 'dart:typed_data';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

/// Backup export and restore of the User_Database (Requirements 12.10, 12.11).
///
/// A backup is a raw SQLite file snapshot. Export uses `VACUUM INTO`, which
/// writes a consistent, compacted copy of the live database. Restore runs the
/// backup through the [UserDatabaseMigrator] first (older backups are
/// migrated; newer-than-supported or corrupt backups are rejected), then
/// replaces the content of the live database in one transaction. A failure
/// leaves the current database untouched.
class BackupService {
  BackupService({required this.db, Directory? tempDirectory})
      : _tempRoot = tempDirectory ?? Directory.systemTemp;

  final UserDatabase db;
  final Directory _tempRoot;

  static const _sqliteMagic = 'SQLite format 3\u0000';

  /// Returns the User_Database content as a single backup file image.
  Future<Uint8List> exportBackup() async {
    final dir = await _tempRoot.createTemp('lkp_backup_export_');
    try {
      final target = File('${dir.path}${Platform.pathSeparator}backup.db');
      await db.customStatement('VACUUM INTO ${_quote(target.path)}');
      return await target.readAsBytes();
    } finally {
      await _deleteDir(dir);
    }
  }

  /// Replaces the User_Database content with [data]. [MigrationFailedError]
  /// when [data] is not a usable backup; the current content is kept.
  Future<Result<void, LkpError>> restoreBackup(Uint8List data) async {
    if (!_looksLikeSqlite(data)) {
      return const Result.failure(
          MigrationFailedError('The backup file is not a valid database.'));
    }
    final dir = await _tempRoot.createTemp('lkp_backup_restore_');
    try {
      final file = File('${dir.path}${Platform.pathSeparator}backup.db');
      await file.writeAsBytes(data, flush: true);

      // Migration path: migrates older backups, rejects newer or corrupt ones.
      final opened = await UserDatabaseMigrator(
        targetVersion: db.migrator.targetVersion,
        steps: db.migrator.steps,
      ).open(file);
      switch (opened) {
        case Failure(:final error):
          return Result.failure(error);
        case Success(:final value):
          final backup = value;
          try {
            final check =
                await backup.customSelect('PRAGMA integrity_check').get();
            if (check.length != 1 || check.single.data.values.first != 'ok') {
              return const Result.failure(
                  MigrationFailedError('The backup file is corrupt.'));
            }
          } catch (_) {
            return const Result.failure(
                MigrationFailedError('The backup file is corrupt.'));
          } finally {
            await backup.close();
          }
      }

      try {
        await _replaceContent(file);
      } catch (_) {
        return const Result.failure(
            MigrationFailedError('Restoring the backup failed.'));
      }
      return const Result.success(null);
    } finally {
      await _deleteDir(dir);
    }
  }

  /// Copies every table of [source] into the live database in one
  /// transaction, so any failure rolls back.
  Future<void> _replaceContent(File source) async {
    await db.customStatement('ATTACH DATABASE ${_quote(source.path)} AS bk');
    try {
      final tables = (await db.customSelect(
              "SELECT name FROM main.sqlite_master WHERE type = 'table' "
              "AND name NOT LIKE 'sqlite_%'")
          .get())
          .map((r) => r.data['name'] as String)
          .toList();
      // Foreign keys cannot be toggled inside a transaction.
      await db.customStatement('PRAGMA foreign_keys = OFF');
      try {
        await db.transaction(() async {
          for (final table in tables.reversed) {
            await db.customStatement('DELETE FROM main.${_ident(table)}');
          }
          for (final table in tables) {
            final cols = (await db
                    .customSelect('PRAGMA main.table_info(${_quote(table)})')
                    .get())
                .map((r) => _ident(r.data['name'] as String))
                .join(', ');
            await db.customStatement(
                'INSERT INTO main.${_ident(table)} ($cols) '
                'SELECT $cols FROM bk.${_ident(table)}');
          }
        });
      } finally {
        await db.customStatement('PRAGMA foreign_keys = ON');
      }
    } finally {
      await db.customStatement('DETACH DATABASE bk');
    }
  }

  bool _looksLikeSqlite(Uint8List data) {
    if (data.length < _sqliteMagic.length) return false;
    for (var i = 0; i < _sqliteMagic.length; i++) {
      if (data[i] != _sqliteMagic.codeUnitAt(i)) return false;
    }
    return true;
  }

  String _quote(String value) => "'${value.replaceAll("'", "''")}'";
  String _ident(String value) => '"${value.replaceAll('"', '""')}"';

  Future<void> _deleteDir(Directory dir) async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  }
}
