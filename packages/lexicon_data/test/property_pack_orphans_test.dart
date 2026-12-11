@Timeout(Duration(minutes: 15))
library;

import 'dart:io';

import 'package:glados/glados.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

Set<String> _senses(File f) {
  final db = sqlite.sqlite3.open(f.path, mode: sqlite.OpenMode.readOnly);
  try {
    return {
      for (final r in db.select('SELECT stable_id FROM word_sense'))
        r.columnAt(0) as String,
    };
  } finally {
    db.dispose();
  }
}

void main() {
  // Feature: language-packs, Property LP7: Orphans across install and remove
  // **Validates: Requirements 5.4, 5.5**
  Glados2(any.int, any.list(any.intInRange(0, 1000)),
          ExploreConfig(numRuns: 100))
      .test(
          'a saved item is orphaned exactly when its sense is in no '
          'installed pack, and is never deleted', (seed, rawOps) async {
    final ops = rawOps.take(8).toList();
    final dir = Directory.systemTemp.createTempSync('lp7_');
    try {
      final release =
          await writeRandomRelease(File('${dir.path}/full.sqlite'), seed);
      final split = await splitRelease(SplitConfig(
        release: release.file,
        outputDirectory: Directory('${dir.path}/packs'),
        version: 'p1',
        tierAssignment: release.tierAssignment,
      ));
      final catalog =
          PackCatalog.parse(split.catalogFile!.readAsStringSync()).valueOrNull!;
      final sensesOf = {
        for (final p in split.packs) p.info.packId: _senses(p.file),
      };
      final allSenses = [for (final s in sensesOf.values) ...s]..sort();

      // Saved items on every sense plus one that no pack has.
      final userFile = File('${dir.path}/user.db');
      final user = (await UserDatabaseMigrator().open(userFile)).valueOrNull!;
      final saved = [...allSenses, 'gone_sense'];
      for (final (i, s) in saved.indexed) {
        await user.customStatement(
            'INSERT INTO saved_vocabulary_items (id, word_sense_stable_id, '
            'headword_snapshot, definition_snapshot, created_at, '
            'last_modified) VALUES (?, ?, ?, ?, 0, 0)',
            ['item$i', s, 'h$i', 'd$i']);
      }
      await user.close();

      final manager = PackManager(
          packDirectory: Directory('${dir.path}/installed'),
          userDatabase: userFile);
      // Flags are only set by a successful install or remove.
      var resolved = false;
      for (final op in ops) {
        final p = split.packs[op % split.packs.length];
        final installed = {for (final i in manager.installed()) i.packId};
        if (installed.contains(p.info.packId)) {
          final dependents = [
            for (final i in manager.installed())
              if (i.dependsOn.contains(p.info.packId)) i.packId,
          ];
          final r = await manager.remove(p.info.packId);
          expect(r.isSuccess, dependents.isEmpty);
          resolved |= r.isSuccess;
        } else {
          final depsIn = p.info.dependsOn.every(installed.contains);
          final r =
              await manager.install(p.file, catalog.entry(p.info.packId)!);
          expect(r.isSuccess, depsIn);
          resolved |= r.isSuccess;
        }
        if (!resolved) continue;

        final present = {
          for (final i in manager.installed()) ...sensesOf[i.packId]!,
        };
        final u = (await UserDatabaseMigrator().open(userFile)).valueOrNull!;
        try {
          final rows = await u
              .customSelect('SELECT word_sense_stable_id, is_orphaned '
                  'FROM saved_vocabulary_items')
              .get();
          expect(rows.length, saved.length);
          for (final r in rows) {
            final sense = r.read<String>('word_sense_stable_id');
            expect(r.read<int>('is_orphaned') != 0, !present.contains(sense),
                reason: sense);
          }
        } finally {
          await u.close();
        }
      }
    } finally {
      dir.deleteSync(recursive: true);
    }
  });
}
