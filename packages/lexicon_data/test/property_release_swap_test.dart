// 100 runs with file User_Databases; schema version 2 creates four more
// tables per database, which can pass the default 30 s on a loaded machine.
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:glados/glados.dart';
import 'package:lexicon_data/src/install/knowledge_database_installer.dart';
import 'package:lexicon_data/src/user/user_database_migrator.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  // Feature: language-knowledge-platform, Property 7: Dataset_Release swap preserves user records
  // **Validates: Requirements 3.8, 3.9, 3.10**
  //
  // Each saved item gets a mode: 0 = id kept in the new release, 1 = id
  // dropped but remapped to a new id present in the release, 2 = id dropped
  // with no remap entry. The remap is delivered either through the release's
  // `id_remap` table or through a remap JSON document.
  Glados2<List<int>, bool>(
    any.list(any.intInRange(0, 3)),
    any.bool,
    ExploreConfig(numRuns: 100),
  ).test(
    'swap keeps every user record: repointed, unchanged, or orphaned with snapshot',
    (rawModes, useJson) async {
      final modes = rawModes.take(10).toList();
      final dir = Directory.systemTemp.createTempSync('prop_release_swap');
      final user =
          (await UserDatabaseMigrator().open(File('${dir.path}/user.db')))
              .valueOrNull!;
      try {
        final releaseSenses = <String>['extra_sense'];
        final remap = <String, String>{};
        for (var i = 0; i < modes.length; i++) {
          await user.customStatement(
              'INSERT INTO saved_vocabulary_items (id, word_sense_stable_id, '
              'headword_snapshot, definition_snapshot, created_at, '
              'last_modified) VALUES (?, ?, ?, ?, 0, 0)',
              ['item$i', 'old$i', 'head$i', 'def$i']);
          switch (modes[i]) {
            case 0:
              releaseSenses.add('old$i');
            case 1:
              releaseSenses.add('new$i');
              remap['old$i'] = 'new$i';
          }
        }

        final rel = File('${dir.path}/release.sqlite');
        final db = sqlite.sqlite3.open(rel.path);
        db.execute('CREATE TABLE word_sense (stable_id TEXT PRIMARY KEY);'
            'CREATE TABLE id_remap (old_stable_id TEXT PRIMARY KEY, '
            'new_stable_id TEXT NOT NULL);');
        for (final s in releaseSenses) {
          db.execute('INSERT INTO word_sense VALUES (?)', [s]);
        }
        if (!useJson) {
          remap.forEach((o, n) =>
              db.execute('INSERT INTO id_remap VALUES (?, ?)', [o, n]));
        }
        db.dispose();

        final result = await KnowledgeDatabaseInstaller().install(
          candidate: rel,
          expectedSha256: await KnowledgeDatabaseInstaller.sha256Of(rel),
          active: File('${dir.path}/knowledge.sqlite'),
          userDatabase: user,
          remapJson: useJson ? jsonEncode(remap) : null,
        );
        expect(result.isSuccess, isTrue);

        final rows = await user
            .customSelect('SELECT id, word_sense_stable_id s, is_orphaned o, '
                'headword_snapshot h, definition_snapshot d '
                'FROM saved_vocabulary_items')
            .get();
        expect(rows.length, modes.length);
        final byId = {for (final r in rows) r.read<String>('id'): r};
        for (var i = 0; i < modes.length; i++) {
          final r = byId['item$i'];
          expect(r, isNotNull, reason: 'item$i must still exist');
          expect(r!.read<String>('h'), 'head$i');
          expect(r.read<String>('d'), 'def$i');
          switch (modes[i]) {
            case 0:
              expect(r.read<String>('s'), 'old$i');
              expect(r.read<int>('o'), 0);
            case 1:
              expect(r.read<String>('s'), 'new$i');
              expect(r.read<int>('o'), 0);
            case 2:
              expect(r.read<String>('s'), 'old$i');
              expect(r.read<int>('o'), 1);
          }
        }
      } finally {
        await user.close();
        dir.deleteSync(recursive: true);
      }
    },
  );
}
