// Generated Knowledge_Database fixture for benchmarks. Rows are written the
// way the import pipeline's Publish stage writes them (pre-folded FTS rows).
import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;

const _syllables = [
  'ba', 'ko', 'mi', 'ta', 'ru', 'ne', 'so', 'li', //
  'pa', 'de', 'vu', 'ha', 'zi', 'go', 'fe', 'ju',
];

/// Deterministic, unique plain lemma for [i] (base-16 syllable encoding).
String plainLemma(int i) {
  final parts = <String>[];
  var n = i;
  do {
    parts.add(_syllables[n % 16]);
    n ~/= 16;
  } while (n > 0);
  return parts.reversed.join();
}

/// Display lemma: every 7th entry carries a diacritic (exercises folding).
String lemmaOf(int i) =>
    i % 7 == 0 ? plainLemma(i).replaceFirst('e', 'ế') : plainLemma(i);

/// A generated Knowledge_Database file with [size] Lexemes.
final class BenchFixture {
  BenchFixture(this.dir, this.file, this.size);
  final Directory dir;
  final File file;
  final int size;

  KnowledgeDatabase openReadOnly() => KnowledgeDatabase.openReadOnly(file);

  void dispose() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

/// Builds the fixture: per Lexeme one WordSense and one Translation, plus the
/// FTS and trigram rows. Returns the generation time via [onDone] callers if
/// they want it; generation itself is not benchmarked.
Future<BenchFixture> buildFixture(int size) async {
  final dir = Directory.systemTemp.createTempSync('lkp_bench_');
  final file = File('${dir.path}${Platform.pathSeparator}knowledge.sqlite');
  final db = KnowledgeDatabase(NativeDatabase(file));
  try {
    await db.customStatement("INSERT INTO language VALUES ('en','English'),"
        "('vi','Vietnamese')");
    await db.customStatement(
        'INSERT INTO source_record (id, source_name, license_id, '
        'attribution_text, language_code, import_timestamp, dataset_version, '
        'verification_status, content_origin) VALUES '
        "('src','bench','CC-BY-SA-4.0','attr','en',1,'1','unverified','imported')");
    const chunk = 5000;
    for (var start = 0; start < size; start += chunk) {
      final end = start + chunk < size ? start + chunk : size;
      await db.batch((b) {
        for (var i = start; i < end; i++) {
          final lemma = lemmaOf(i);
          final folded = plainLemma(i);
          final id = 'lex-$i';
          final sense = 's-$i';
          final tr = 't-$i';
          final def = 'meaning of $folded';
          b.customStatement(
              'INSERT INTO lexeme VALUES (?,?,?,?,?,?)',
              [id, lemma, folded, 'en', 'noun', 'src']);
          b.customStatement(
              'INSERT INTO word_sense VALUES (?,?,?,?,?,?)',
              [sense, id, def, 'en', 0, 'src']);
          b.customStatement(
              'INSERT INTO translation (stable_id, word_sense_id, lexeme_id, '
              'sense_unknown, target_text, folded_target_text, '
              'target_language_code, source_record_id) '
              'VALUES (?,?,NULL,0,?,?,?,?)',
              [tr, sense, 'nghĩa $i', 'nghia $i', 'vi', 'src']);
          b.customStatement('INSERT INTO lexeme_fts VALUES (?,?,?)',
              [id, lemma, folded]);
          b.customStatement(
              'INSERT INTO lemma_trigram VALUES (?,?)', [id, lemma]);
          b.customStatement(
              'INSERT INTO definition_fts VALUES (?,?)', [sense, def]);
          b.customStatement('INSERT INTO translation_fts VALUES (?,?,?)',
              [tr, 'nghĩa $i', 'nghia $i']);
        }
      });
    }
    await db.customStatement('ANALYZE');
  } finally {
    await db.close();
  }
  return BenchFixture(dir, file, size);
}
