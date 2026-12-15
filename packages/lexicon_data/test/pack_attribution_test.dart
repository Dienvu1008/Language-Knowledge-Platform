import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

/// Pack format 4: shared attribution texts stored once
/// (vocabulary-selection D9, Requirement 5.3, 5.4).
void main() {
  test('shared texts move to source_attribution, distinct ones stay', () {
    final db = sqlite.sqlite3.openInMemory();
    addTearDown(db.dispose);
    db.execute('CREATE TABLE source_record (id TEXT PRIMARY KEY, '
        'source_name TEXT, license_id TEXT, attribution_text TEXT, '
        'language_code TEXT, dataset_version TEXT)');
    final rows = [
      ('a', 'dict', 'CC-BY-SA-4.0', 'Wiktionary', 'en', 'd1'),
      ('b', 'dict', 'CC-BY-SA-4.0', 'Wiktionary', 'en', 'd1'),
      ('c', 'dict', 'CC-BY-SA-4.0', 'Wiktionary', 'en', 'd1'),
      ('d', 'dict', 'CC-BY-SA-4.0', 'Wiktionary', 'vi', 'd1'),
      ('e', 'tatoeba', 'CC-BY-2.0-FR', 'Sentence #1 by ann', 'en', 't1'),
      ('f', 'tatoeba', 'CC-BY-2.0-FR', 'Sentence #2 by bob', 'en', 't1'),
    ];
    for (final r in rows) {
      db.execute('INSERT INTO source_record VALUES (?, ?, ?, ?, ?, ?)',
          [r.$1, r.$2, r.$3, r.$4, r.$5, r.$6]);
    }
    expect(compactAttributions(db), 3);
    expect(
        db.select('SELECT * FROM source_attribution').map((r) => r.values),
        [
          ['dict', 'd1', 'CC-BY-SA-4.0', 'en', 'Wiktionary']
        ]);
    final stored = {
      for (final r in db.select('SELECT id, attribution_text FROM '
          'source_record ORDER BY id'))
        r.columnAt(0): r.columnAt(1),
    };
    expect(stored, {
      'a': '',
      'b': '',
      'c': '',
      'd': 'Wiktionary', // alone in its group
      'e': 'Sentence #1 by ann',
      'f': 'Sentence #2 by bob',
    });
    final resolved = [
      for (final r in db.select('SELECT ${resolvedAttributionSql('s', 'main')} '
          'FROM source_record s ORDER BY id'))
        r.columnAt(0),
    ];
    expect(resolved, [for (final r in rows) r.$4]);
  });

  test('a split pack is format 4 and reads the full attribution', () async {
    final tmp = Directory.systemTemp.createTempSync('lkp_attr_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final release = File('${tmp.path}/release.sqlite');
    // Find a seed whose release has a shared dictionary text.
    late RandomRelease r;
    for (var seed = 1;; seed++) {
      r = await writeRandomRelease(release, seed);
      final db =
          sqlite.sqlite3.open(release.path, mode: sqlite.OpenMode.readOnly);
      final shared = db.select("SELECT 1 FROM source_record WHERE "
          "source_name = 'dict' GROUP BY license_id, language_code "
          'HAVING count(*) > 1');
      db.dispose();
      if (shared.isNotEmpty) break;
    }
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: r.tierAssignment));
    expect(split.ok, isTrue);
    var emptied = 0;
    for (final p in split.packs) {
      expect(p.info.formatVersion, KnowledgeDatabase.packFormatVersion);
      final db =
          sqlite.sqlite3.open(p.file.path, mode: sqlite.OpenMode.readOnly);
      final ids = [
        for (final row in db.select(
            "SELECT id FROM source_record WHERE attribution_text = ''"))
          row.columnAt(0) as String,
      ];
      db.dispose();
      emptied += ids.length;
      final repos = (await KnowledgeRepositories.openReadOnly(p.file))
          .valueOrNull!;
      try {
        for (final id in ids) {
          final s = await repos.lexemes.getSourceRecord(StableId(id));
          expect(s!.provenance.attributionText, startsWith('Dictionary, '));
        }
      } finally {
        await repos.close();
      }
    }
    expect(emptied, greaterThan(0));
    final diff = compareSplit(release, [for (final p in split.packs) p.file]);
    for (final e in diff.entries) {
      expect(e.value, (missing: 0, extra: 0), reason: e.key);
    }
  });
}
