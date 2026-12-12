import 'dart:io';

import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/src/user/user_database_migrator.dart';

/// Creates files at version 1 with no steps, the starting point below.
UserDatabaseMigrator _v1() =>
    UserDatabaseMigrator(targetVersion: 1, steps: const []);

void main() {
  // Feature: language-knowledge-platform, Property 6: User database migration is all-or-nothing
  // **Validates: Requirements 3.6**
  Glados2<int, int>(
    any.intInRange(1, 7), // number of pending steps
    any.intInRange(0, 6), // failure position (reduced modulo step count)
    ExploreConfig(numRuns: 100),
  ).test(
    'a failed migration leaves the file byte-identical and reports failure',
    (stepCount, failureSeed) async {
      final failAt = failureSeed % stepCount;
      final dir = Directory.systemTemp.createTempSync('prop_migration');
      try {
        final file = File('${dir.path}/user.sqlite');
        await (await _v1().open(file)).valueOrNull!.close();
        final before = file.readAsBytesSync();

        final migrator = UserDatabaseMigrator(
          targetVersion: 1 + stepCount,
          steps: [
            for (var i = 0; i < stepCount; i++)
              UserMigrationStep(
                from: 1 + i,
                to: 2 + i,
                run: (m) async {
                  // Real schema change before the injected failure point.
                  await m.database
                      .customStatement('CREATE TABLE prop_step_$i (x INTEGER)');
                  if (i == failAt) throw StateError('injected failure');
                },
              ),
          ],
        );

        final result = await migrator.open(file);

        expect(result.isSuccess, isFalse);
        expect(result.errorOrNull, isA<MigrationFailedError>());
        expect(file.readAsBytesSync(), before);
      } finally {
        dir.deleteSync(recursive: true);
      }
    },
  );
}
