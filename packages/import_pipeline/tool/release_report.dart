// Prints integrity checks and figures for release notes of a built
// Dataset_Release: `dart run tool/release_report.dart <knowledge.sqlite> [word ...]`.
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/release_report.dart <knowledge.sqlite> [word ...]');
    exitCode = 64;
    return;
  }
  final db = sqlite3.open(args.first, mode: OpenMode.readOnly);
  int count(String sql) => db.select(sql).first.columnAt(0) as int;
  final hasLinks = count("SELECT count(*) FROM sqlite_master WHERE name = 'example_link'") > 0;

  stdout.writeln('== Integrity (each must be 0)');
  final checks = <String, String>{
    'senses without lexeme':
        'SELECT count(*) FROM word_sense w WHERE NOT EXISTS (SELECT 1 FROM lexeme x WHERE x.stable_id = w.lexeme_id)',
    'examples with a missing sense':
        'SELECT count(*) FROM example_sentence e WHERE e.word_sense_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM word_sense w WHERE w.stable_id = e.word_sense_id)',
    'examples with a missing lexeme':
        'SELECT count(*) FROM example_sentence e WHERE e.lexeme_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM lexeme x WHERE x.stable_id = e.lexeme_id)',
    'records with a missing source record':
        'SELECT (SELECT count(*) FROM lexeme x WHERE NOT EXISTS (SELECT 1 FROM source_record s WHERE s.id = x.source_record_id)) + (SELECT count(*) FROM example_sentence e WHERE NOT EXISTS (SELECT 1 FROM source_record s WHERE s.id = e.source_record_id))',
    'translations with a missing target':
        'SELECT count(*) FROM translation t WHERE (t.word_sense_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM word_sense w WHERE w.stable_id = t.word_sense_id)) OR (t.lexeme_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM lexeme x WHERE x.stable_id = t.lexeme_id))',
    'pronunciations with a missing lexeme':
        'SELECT count(*) FROM pronunciation p WHERE p.lexeme_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM lexeme x WHERE x.stable_id = p.lexeme_id)',
    'duplicate lexemes (language, lemma, part of speech)':
        'SELECT count(*) FROM (SELECT 1 FROM lexeme GROUP BY language_code, lemma, part_of_speech HAVING count(*) > 1)',
    if (hasLinks) ...{
      'dangling example links':
          'SELECT count(*) FROM example_link l WHERE NOT EXISTS (SELECT 1 FROM example_sentence e WHERE e.stable_id = l.example_id) OR NOT EXISTS (SELECT 1 FROM lexeme x WHERE x.stable_id = l.lexeme_id)',
      'dangling example translations':
          'SELECT count(*) FROM example_translation t WHERE NOT EXISTS (SELECT 1 FROM example_sentence e WHERE e.stable_id = t.example_id) OR NOT EXISTS (SELECT 1 FROM example_sentence e WHERE e.stable_id = t.translation_example_id)',
      'examples attached to nothing':
          'SELECT count(*) FROM example_sentence e WHERE e.word_sense_id IS NULL AND e.lexeme_id IS NULL AND NOT EXISTS (SELECT 1 FROM example_link l WHERE l.example_id = e.stable_id)',
    },
  };
  for (final c in checks.entries) {
    stdout.writeln('${c.key}: ${count(c.value)}');
  }

  stdout.writeln('== Source records by source and license');
  for (final r in db.select('SELECT source_name, license_id, count(*) FROM source_record GROUP BY 1, 2 ORDER BY 1, 2')) {
    stdout.writeln('${r.columnAt(0)} | ${r.columnAt(1)} | ${r.columnAt(2)}');
  }
  stdout.writeln('== PRAGMA user_version: ${count('PRAGMA user_version')}');

  if (!hasLinks) return;
  stdout.writeln('== Corpus sentences');
  for (final r in db.select(
      'SELECT e.language_code, count(*) FROM example_sentence e WHERE e.word_sense_id IS NULL AND e.lexeme_id IS NULL GROUP BY 1 ORDER BY 1')) {
    stdout.writeln('sentences ${r.columnAt(0)}: ${r.columnAt(1)}');
  }
  for (final r in db.select(
      'SELECT x.language_code, count(DISTINCT l.lexeme_id), count(*) FROM example_link l JOIN lexeme x ON x.stable_id = l.lexeme_id GROUP BY 1 ORDER BY 1')) {
    stdout.writeln('lexemes with links ${r.columnAt(0)}: ${r.columnAt(1)} (links ${r.columnAt(2)})');
  }
  stdout.writeln('sentences with a translation: ${count('SELECT count(DISTINCT example_id) FROM example_translation')}');
  for (final r in db.select('SELECT n, count(*) FROM (SELECT count(*) AS n FROM example_link GROUP BY lexeme_id) GROUP BY n ORDER BY n')) {
    stdout.writeln('lexemes with ${r.columnAt(0)} link(s): ${r.columnAt(1)}');
  }

  for (final word in args.skip(1)) {
    stdout.writeln('== "$word"');
    final rows = db.select(
        'SELECT x.part_of_speech, l.rank, e.stable_id, e.sentence_text, s.license_id, s.attribution_text '
        'FROM lexeme x JOIN example_link l ON l.lexeme_id = x.stable_id '
        'JOIN example_sentence e ON e.stable_id = l.example_id JOIN source_record s ON s.id = e.source_record_id '
        'WHERE x.lemma = ? ORDER BY x.part_of_speech, l.rank',
        [word]);
    for (final r in rows) {
      stdout.writeln('[${r.columnAt(0)} #${r.columnAt(1)}] ${r.columnAt(3)}  (${r.columnAt(4)}: ${r.columnAt(5)})');
      for (final t in db.select(
          'SELECT e.sentence_text FROM example_translation t JOIN example_sentence e ON e.stable_id = t.translation_example_id WHERE t.example_id = ?',
          [r.columnAt(2)])) {
        stdout.writeln('    -> ${t.columnAt(0)}');
      }
    }
    if (rows.isEmpty) stdout.writeln('(no linked sentences)');
  }
  db.dispose();
}
