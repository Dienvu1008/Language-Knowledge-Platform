// 100 runs with file User_Databases; schema version 2 creates four more
// tables per database, which can pass the default 30 s on a loaded machine.
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:glados/glados.dart';
import 'package:lexicon_data/src/install/knowledge_database_installer.dart';
import 'package:lexicon_data/src/user/user_database_migrator.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  // Feature: language-knowledge-platform, Property 8: Rejected Dataset_Release leaves prior release active
  // **Validates: Requirements 3.11**
  Glados3<int, int, int>(
    any.intInRange(0, 6), // senses in the prior release
    any.intInRange(0, 3), // rejection kind
    any.intInRange(0, 1000), // varies checksum / candidate content
    ExploreConfig(numRuns: 100),
  ).test(
    'a release failing verification leaves the active database unchanged',
    (senseCount, kind, salt) async {
      final dir = Directory.systemTemp.createTempSync('prop_rejected');
      final user =
          (await UserDatabaseMigrator().open(File('${dir.path}/user.db')))
              .valueOrNull!;
      try {
        File makeRelease(String name, List<String> ids) {
          final f = File('${dir.path}/$name');
          final db = sqlite.sqlite3.open(f.path);
          db.execute('CREATE TABLE word_sense (stable_id TEXT PRIMARY KEY);'
              'CREATE TABLE id_remap (old_stable_id TEXT PRIMARY KEY, '
              'new_stable_id TEXT NOT NULL);');
          for (final s in ids) {
            db.execute('INSERT INTO word_sense VALUES (?)', [s]);
          }
          db.dispose();
          return f;
        }

        final active =
            makeRelease('knowledge.sqlite', [for (var i = 0; i < senseCount; i++) 'p$i']);
        await user.customStatement(
            'INSERT INTO saved_vocabulary_items (id, word_sense_stable_id, '
            "headword_snapshot, definition_snapshot, created_at, last_modified) "
            "VALUES ('a', 'gone', 'hw', 'def', 0, 0)");
        final before = active.readAsBytesSync();
        final rowsBefore = (await user
                .customSelect('SELECT id, word_sense_stable_id, is_orphaned '
                    'FROM saved_vocabulary_items')
                .get())
            .map((r) => r.data.toString())
            .toList();

        late File candidate;
        late String expected;
        switch (kind) {
          case 0: // wrong checksum on a valid database
            candidate = makeRelease('cand.sqlite', ['n$salt']);
            expected = (await KnowledgeDatabaseInstaller.sha256Of(candidate))
                .replaceRange(0, 1, salt.isEven ? '0' : 'f');
            if (expected == await KnowledgeDatabaseInstaller.sha256Of(candidate)) {
              expected = '1' * 64;
            }
          case 1: // matching checksum but not a usable SQLite database
            candidate = File('${dir.path}/cand.sqlite')
              ..writeAsBytesSync(List<int>.generate(50 + salt, (i) => i % 251));
            expected = await KnowledgeDatabaseInstaller.sha256Of(candidate);
          default: // candidate file missing
            candidate = File('${dir.path}/missing_$salt.sqlite');
            expected = '0' * 64;
        }

        final result = await KnowledgeDatabaseInstaller().install(
            candidate: candidate,
            expectedSha256: expected,
            active: active,
            userDatabase: user);

        expect(result.isFailure, isTrue);
        expect(active.readAsBytesSync(), before);
        expect(File('${active.path}.tmp').existsSync(), isFalse);
        final rowsAfter = (await user
                .customSelect('SELECT id, word_sense_stable_id, is_orphaned '
                    'FROM saved_vocabulary_items')
                .get())
            .map((r) => r.data.toString())
            .toList();
        expect(rowsAfter, rowsBefore);
      } finally {
        await user.close();
        dir.deleteSync(recursive: true);
      }
    },
  );
}
