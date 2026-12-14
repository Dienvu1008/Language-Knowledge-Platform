// Measures, read-only on a finished release, the queries that the publish
// step runs after copying records, to find where a build spends its time
// (german-language task 5): the ExampleLinker lemma lookups on a sample of
// corpus sentences (extrapolated to all), the integrity checks and the
// unreferenced source record query.
//
// Usage: dart run tool/publish_probe.dart <release.sqlite> [sample size]
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart';

PreparedStatement? _exact;
PreparedStatement exactStmt(Database db) => _exact ??= db.prepare(
    'SELECT stable_id FROM lexeme WHERE language_code = ? AND lemma = ?');

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/publish_probe.dart <release> [n]');
    exitCode = 64;
    return;
  }
  final n = args.length > 1 ? int.parse(args[1]) : 5000;
  final db = sqlite3.open(args.first, mode: OpenMode.readOnly);
  // Same page cache as the build.
  db.execute('PRAGMA cache_size = -262144');
  final sw = Stopwatch()..start();
  String t() {
    final s = (sw.elapsedMilliseconds / 1000).toStringAsFixed(1);
    sw.reset();
    return '$s s';
  }

  try {
    final corpus = db.select('SELECT count(*) FROM example_sentence '
            'WHERE word_sense_id IS NULL AND lexeme_id IS NULL')
        .first
        .columnAt(0) as int;
    stdout.writeln('corpus sentences in the release: $corpus (${t()})');
    final total = db.select('SELECT max(rowid) FROM example_sentence')
        .first
        .columnAt(0) as int;
    final step = total ~/ (n * 3) + 1;
    final sample = db.select(
        'SELECT sentence_text, language_code FROM example_sentence '
        'WHERE word_sense_id IS NULL AND lexeme_id IS NULL AND rowid % ? = 0 '
        'LIMIT ?',
        [step, n]);
    stdout.writeln('sample ${sample.length} sentences (${t()})');

    final exact = db.prepare('SELECT stable_id FROM lexeme '
        'WHERE language_code = ? AND lemma = ? ORDER BY stable_id');
    final form = db.prepare('SELECT DISTINCT f.lexeme_id FROM lexeme_form f '
        'JOIN lexeme x ON x.stable_id = f.lexeme_id '
        'WHERE x.language_code = ? AND f.form_text = ? ORDER BY f.lexeme_id');
    // The case-folded lookup uses a temp table in the build; its index has
    // the same shape, so the folded text against lemma stands in for it.
    const tokenizer = DefaultUnicodeStrategy();
    var queries = 0;
    for (final row in sample) {
      final lang = row.columnAt(1) as String;
      final tokens = [
        for (final s in tokenizer.tokenize(row.columnAt(0) as String)) s.text,
      ];
      List<String> lookup(String text, {required bool exact_}) {
        queries++;
        final hits = [
          for (final r in exact.select([lang, text])) r.columnAt(0) as String,
        ];
        if (!exact_ || hits.isNotEmpty) return hits;
        queries++;
        return [
          for (final r in form.select([lang, text])) r.columnAt(0) as String,
        ];
      }

      longestMatches(
          tokens, (text, {required exact}) => lookup(text, exact_: exact));
    }
    final ms = sw.elapsedMilliseconds;
    stdout.writeln('lookups: $queries queries for ${sample.length} sentences '
        'in ${t()}; about ${(ms * corpus / sample.length / 60000).round()} '
        'min for all corpus sentences of the release (the build also had '
        'the dropped ones)');
    // The same lookups behind the linker's key filter.
    final keys = LemmaKeyFilter();
    for (final lang in {for (final r in sample) r.columnAt(1) as String}) {
      for (final r in db.select(
          'SELECT lemma FROM lexeme WHERE language_code = ?', [lang])) {
        final l = r.columnAt(0) as String;
        keys
          ..add(lang, l)
          ..add(lang, l.toLowerCase());
      }
    }
    final langs = {for (final r in sample) r.columnAt(1) as String};
    final forms = db.prepare('SELECT form_text FROM lexeme_form');
    final c = forms.selectCursor();
    while (c.moveNext()) {
      final form = c.current.columnAt(0) as String;
      for (final lang in langs) {
        keys.add(lang, form);
      }
    }
    forms.dispose();
    keys.seal();
    stdout.writeln('key filter: ${keys.length} keys (${t()})');
    var filtered = 0;
    // Other sentences than the first pass, so that its page cache does not
    // help.
    final sample2 = db.select(
        'SELECT sentence_text, language_code FROM example_sentence '
        'WHERE word_sense_id IS NULL AND lexeme_id IS NULL AND rowid % ? = 1 '
        'LIMIT ?',
        [step, sample.length]);
    sw.reset();
    for (final row in sample2) {
      final lang = row.columnAt(1) as String;
      final tokens = [
        for (final s in tokenizer.tokenize(row.columnAt(0) as String)) s.text,
      ];
      longestMatches(tokens, (text, {required exact}) {
        if (!keys.mayContain(lang, text)) return const [];
        filtered++;
        return [
          for (final r in exactStmt(db).select([lang, text]))
            r.columnAt(0) as String,
        ];
      });
    }
    final ms2 = sw.elapsedMilliseconds;
    stdout.writeln('with the filter: $filtered queries for '
        '${sample2.length} sentences in ${t()}; about '
        '${(ms2 * corpus / sample2.length / 60000).round()} min');
    exact.dispose();
    form.dispose();

    for (final (name, sql) in [
      (
        'integrity: links without example',
        'SELECT count(*) FROM example_link l WHERE NOT EXISTS (SELECT 1 FROM '
            'example_sentence e WHERE e.stable_id = l.example_id)'
      ),
      (
        'integrity: translations with a missing sentence',
        'SELECT count(*) FROM example_translation t WHERE NOT EXISTS '
            '(SELECT 1 FROM example_sentence e WHERE e.stable_id = '
            't.example_id) OR NOT EXISTS (SELECT 1 FROM example_sentence e '
            'WHERE e.stable_id = t.translation_example_id)'
      ),
      (
        'integrity: unattached sentences',
        'SELECT count(*) FROM example_sentence e WHERE e.word_sense_id IS '
            'NULL AND e.lexeme_id IS NULL AND NOT EXISTS (SELECT 1 FROM '
            'example_link l WHERE l.example_id = e.stable_id)'
      ),
      (
        'unreferenced source records',
        'SELECT count(*) FROM source_record WHERE id NOT IN (SELECT '
            'source_record_id FROM lexeme UNION SELECT source_record_id FROM '
            'word_sense UNION SELECT source_record_id FROM translation UNION '
            'SELECT source_record_id FROM pronunciation UNION SELECT '
            'source_record_id FROM example_sentence UNION SELECT '
            'source_record_id FROM word_relation)'
      ),
    ]) {
      final c = db.select(sql).first.columnAt(0);
      stdout.writeln('$name: $c (${t()})');
    }
  } finally {
    _exact?.dispose();
    db.dispose();
  }
}
