@Timeout(Duration(minutes: 10))
library;

import 'dart:io';

import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  // Feature: chinese-language, Property ZH5: Packs with Word_Frequency
  // **Validates: Requirements 5.1, 5.2**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'the split stays lossless and self-contained with word_frequency, '
      'which holds exactly the words of each Chinese pack', (seed) async {
    final dir = Directory.systemTemp.createTempSync('zh5_');
    try {
      final release =
          await writeRandomRelease(File('${dir.path}/full.sqlite'), seed);
      final rnd = Random(seed);
      // Random Zipf values for some Chinese lemmas and Traditional forms,
      // plus a word the release does not have.
      final src = sqlite.sqlite3
          .open(release.file.path, mode: sqlite.OpenMode.readOnly);
      final zhWords = {
        for (final r in src.select("SELECT lemma FROM lexeme WHERE "
            "language_code = 'zh' UNION SELECT f.form_text FROM lexeme_form f "
            "JOIN lexeme l ON l.stable_id = f.lexeme_id WHERE "
            "l.language_code = 'zh' AND f.kind = 'traditional'"))
          r.columnAt(0) as String,
      };
      src.dispose();
      final zipf = <String, double>{
        for (final w in zhWords)
          if (rnd.nextBool()) w: (100 + rnd.nextInt(600)) / 100,
        '不在': 4.5,
      };
      final freqFile = File('${dir.path}/word_frequencies.tsv')
        ..writeAsStringSync([
          for (final e in zipf.entries)
            'zh\t${e.key}\t${e.value.toStringAsFixed(2)}',
        ].join('\n'));

      final result = await splitRelease(SplitConfig(
        release: release.file,
        outputDirectory: Directory('${dir.path}/packs'),
        version: 'p1',
        tierAssignment: release.tierAssignment,
        wordFrequencies: freqFile,
      ));
      expect(result.violations, isEmpty);
      expect(result.catalogFile, isNotNull);
      final files = [for (final p in result.packs) p.file];
      final diff = compareSplit(release.file, files);
      for (final e in diff.entries) {
        expect(e.value, (missing: 0, extra: 0), reason: e.key);
      }

      final expected = <String, double?>{};
      for (final p in result.packs) {
        final db =
            sqlite.sqlite3.open(p.file.path, mode: sqlite.OpenMode.readOnly);
        try {
          final hasTable = db.select("SELECT 1 FROM sqlite_master WHERE "
              "type = 'table' AND name = 'word_frequency'").isNotEmpty;
          expect(p.info.formatVersion, 5);
          if (p.info.language!.tag != 'zh') {
            expect(hasTable, isFalse, reason: p.info.packId);
            continue;
          }
          expect(hasTable, isTrue, reason: p.info.packId);
          final own = {
            for (final r in db.select("SELECT lemma FROM lexeme UNION "
                "SELECT form_text FROM lexeme_form WHERE kind = 'traditional'"))
              r.columnAt(0) as String,
          };
          final rows = {
            for (final r in db.select('SELECT language_code, word, zipf '
                'FROM word_frequency'))
              r.columnAt(1) as String: (r.columnAt(0), r.columnAt(2)),
          };
          expect(rows.keys.toSet(), own);
          for (final e in rows.entries) {
            expect(e.value, ('zh', zipf[e.key]), reason: e.key);
          }
          expect((p.manifest['counts']! as Map)['wordFrequency'], own.length);
          for (final w in own) {
            final v = zipf[w];
            if (!expected.containsKey(w) ||
                (v != null && (expected[w] == null || v > expected[w]!))) {
              expected[w] = v;
            }
          }
        } finally {
          db.dispose();
        }
      }

      // Read through the Pack_Set.
      final set = (await KnowledgePackSet.open(files)).valueOrNull!;
      try {
        expect(await set.wordFrequencies(LanguageCode('zh')), expected);
        expect(await set.wordFrequencies(LanguageCode('en')), isEmpty);
      } finally {
        await set.close();
      }
    } finally {
      dir.deleteSync(recursive: true);
    }
  });
}
