import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/src/user/user_database.dart';
import 'package:lexicon_data/src/user/user_database_migrator.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

/// A migrator that creates files at version 1 with no steps, as a starting
/// point for the step tests below.
UserDatabaseMigrator _v1() =>
    UserDatabaseMigrator(targetVersion: 1, steps: const []);

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('user_migrator');
    file = File('${dir.path}/user.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  int versionOf(File f) {
    final db = sqlite.sqlite3.open(f.path);
    try {
      return db.select('PRAGMA user_version').first.values.first as int;
    } finally {
      db.dispose();
    }
  }

  test('creates a new database at the target version', () async {
    final result = await UserDatabaseMigrator().open(file);
    expect(result.isSuccess, isTrue);
    await result.valueOrNull!.close();
    expect(versionOf(file), UserDatabase.currentSchemaVersion);
  });

  test('applies pending steps in order in one transaction', () async {
    await (await _v1().open(file)).valueOrNull!.close();
    final order = <int>[];
    final migrator = UserDatabaseMigrator(targetVersion: 3, steps: [
      UserMigrationStep(
          from: 2,
          to: 3,
          run: (m) async {
            order.add(2);
            await m.database.customStatement('CREATE TABLE t3 (x INTEGER)');
          }),
      UserMigrationStep(
          from: 1,
          to: 2,
          run: (m) async {
            order.add(1);
            await m.database.customStatement('CREATE TABLE t2 (x INTEGER)');
          }),
    ]);
    final db = (await migrator.open(file)).valueOrNull!;
    await db.close();
    expect(order, [1, 2]);
    expect(versionOf(file), 3);
  });

  test('failed step leaves the file unchanged and returns MigrationFailedError',
      () async {
    await (await _v1().open(file)).valueOrNull!.close();
    final before = file.readAsBytesSync();
    final migrator = UserDatabaseMigrator(targetVersion: 3, steps: [
      UserMigrationStep(
          from: 1,
          to: 2,
          run: (m) =>
              m.database.customStatement('CREATE TABLE t2 (x INTEGER)')),
      UserMigrationStep(
          from: 2, to: 3, run: (m) async => throw StateError('boom')),
    ]);
    final result = await migrator.open(file);
    expect(result.errorOrNull, isA<MigrationFailedError>());
    expect(versionOf(file), 1);
    expect(file.readAsBytesSync(), before);
  });

  test('missing step is reported as a failure', () async {
    await (await _v1().open(file)).valueOrNull!.close();
    final result =
        await UserDatabaseMigrator(targetVersion: 2, steps: const []).open(file);
    expect(result.errorOrNull, isA<MigrationFailedError>());
    expect(versionOf(file), 1);
  });
}
