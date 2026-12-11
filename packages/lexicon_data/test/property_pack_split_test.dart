@Timeout(Duration(minutes: 10))
library;

import 'dart:io';

import 'package:glados/glados.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

Future<(RandomRelease, SplitResult)> _split(
    Directory dir, int seed, String out) async {
  final release =
      await writeRandomRelease(File('${dir.path}/full.sqlite'), seed);
  final result = await splitRelease(SplitConfig(
    release: release.file,
    outputDirectory: Directory('${dir.path}/$out'),
    version: 'p1',
    tierAssignment: release.tierAssignment,
  ));
  return (release, result);
}

void main() {
  // Feature: language-packs, Property LP1: Lossless split
  // Feature: language-packs, Property LP3: Hard_References resolve within each pack
  // **Validates: Requirements 1.3, 1.4, 1.5, 2.3, 2.5**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'the union of the packs equals the release, and every pack is '
      'self-contained in one language', (seed) async {
    final dir = Directory.systemTemp.createTempSync('lp1_');
    try {
      final (release, result) = await _split(dir, seed, 'packs');
      // LP3: the splitter's own Hard_Reference and language checks.
      expect(result.violations, isEmpty);
      expect(result.catalogFile, isNotNull);

      // LP1: per table, no row missing and no row added.
      final diff =
          compareSplit(release.file, [for (final p in result.packs) p.file]);
      for (final e in diff.entries) {
        expect(e.value, (missing: 0, extra: 0), reason: e.key);
      }

      // Every lexeme is in exactly one pack, of its own language.
      final seen = <String>{};
      for (final p in result.packs) {
        final db = sqlite.sqlite3
            .open(p.file.path, mode: sqlite.OpenMode.readOnly);
        try {
          for (final r in db.select('SELECT stable_id, language_code '
              'FROM lexeme')) {
            expect(seen.add(r.columnAt(0) as String), isTrue);
            expect(r.columnAt(1), p.info.language!.tag);
          }
          // A shared corpus sentence is an identical copy (D3); compareSplit
          // already rejects differing copies as extra rows.
          expect(
              db.select('SELECT count(*) FROM example_link l WHERE NOT EXISTS '
                  '(SELECT 1 FROM example_sentence e '
                  'WHERE e.stable_id = l.example_id)').first.columnAt(0),
              0);
        } finally {
          db.dispose();
        }
      }
      final src = sqlite.sqlite3
          .open(release.file.path, mode: sqlite.OpenMode.readOnly);
      try {
        expect(seen.length,
            src.select('SELECT count(*) FROM lexeme').first.columnAt(0));
      } finally {
        src.dispose();
      }
    } finally {
      dir.deleteSync(recursive: true);
    }
  });

  // Feature: vocabulary-selection, Property VS3: Lossless split relative to the selection
  // **Validates: Requirements 3.1, 3.2, 3.4**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'with tier none, the packs equal the release restricted to the '
      'selected lexemes', (seed) async {
    final dir = Directory.systemTemp.createTempSync('vs3_');
    try {
      final release = await writeRandomRelease(
          File('${dir.path}/full.sqlite'), seed,
          tiers: false);
      final src = sqlite.sqlite3
          .open(release.file.path, mode: sqlite.OpenMode.readOnly);
      final ids = [
        for (final r in src.select('SELECT stable_id FROM lexeme '
            'ORDER BY stable_id'))
          r.columnAt(0) as String,
      ];
      src.dispose();
      // Random tiers; unlisted lexemes are none by default.
      final rnd = Random(seed);
      final lines = <String>[];
      final selected = <String>{};
      for (final id in ids) {
        switch (rnd.nextInt(4)) {
          case 0:
            lines.add('$id\tcore');
            selected.add(id);
          case 1:
            lines.add('$id\text');
            selected.add(id);
          case 2:
            lines.add('$id\tnone');
        }
      }
      final tiers = File('${dir.path}/tiers.tsv')
        ..writeAsStringSync(lines.join('\n'));
      final result = await splitRelease(SplitConfig(
        release: release.file,
        outputDirectory: Directory('${dir.path}/packs'),
        version: 'p1',
        tierAssignment: tiers,
        defaultTier: null,
      ));
      expect(result.violations, isEmpty);
      final files = [for (final p in result.packs) p.file];
      final inPacks = <String>{};
      for (final f in files) {
        final db = sqlite.sqlite3.open(f.path, mode: sqlite.OpenMode.readOnly);
        for (final r in db.select('SELECT stable_id FROM lexeme')) {
          inPacks.add(r.columnAt(0) as String);
        }
        db.dispose();
      }
      expect(inPacks, selected);
      if (files.isEmpty) return;
      final diff = compareSplit(release.file, files, selection: tiers);
      for (final e in diff.entries) {
        expect(e.value, (missing: 0, extra: 0), reason: e.key);
      }
    } finally {
      dir.deleteSync(recursive: true);
    }
  });

  // Feature: language-packs, Property LP2: Deterministic split
  // **Validates: Requirements 2.4**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'splitting twice gives byte-identical packs and catalog', (seed) async {
    final dir = Directory.systemTemp.createTempSync('lp2_');
    try {
      final (_, a) = await _split(dir, seed, 'a');
      final (_, b) = await _split(dir, seed, 'b');
      expect([for (final p in b.packs) p.info.packId],
          [for (final p in a.packs) p.info.packId]);
      for (var i = 0; i < a.packs.length; i++) {
        expect(b.packs[i].file.readAsBytesSync(),
            a.packs[i].file.readAsBytesSync());
      }
      expect(b.catalogFile!.readAsStringSync(),
          a.catalogFile!.readAsStringSync());
    } finally {
      dir.deleteSync(recursive: true);
    }
  });
}
