// Prints what the selector sees for a few Words: lexeme rows, selection
// metadata, wordfreq values of each part and the number of Tatoeba
// sentences containing the Word.
//
//   dart run tool/word_signals.dart <release.sqlite> <metadata.sqlite>
//       <lang> <freq.msgpack.gz> <sentences.tsv> <word>...
import 'dart:io';

import 'package:import_pipeline/src/selection/cbpack.dart';
import 'package:sqlite3/sqlite3.dart';

void main(List<String> args) {
  if (args.length < 6) {
    stderr.writeln('usage: word_signals <release> <metadata> <lang> '
        '<freq> <sentences> <word>...');
    exit(64);
  }
  final [release, metadata, lang, freq, sentences, ...given] = args;
  // `@file` reads one Word per line (UTF-8), avoiding console encodings.
  final words = [
    for (final w in given)
      if (w.startsWith('@'))
        ...File(w.substring(1)).readAsLinesSync().where((l) => l.isNotEmpty)
      else
        w,
  ];
  final table = readCbpack(File(freq));
  final db = sqlite3.open(release, mode: OpenMode.readOnly);
  db.execute('ATTACH DATABASE ? AS meta', [metadata]);
  final lines = File(sentences).readAsLinesSync();
  for (final w in words) {
    stdout.writeln('== $w');
    final rows = db.select(
        'SELECT x.*, m.form_of_only, m.proper_noun, m.tags FROM main.lexeme x '
        'LEFT JOIN meta.lexeme_meta m ON m.lexeme_id = x.stable_id '
        'WHERE x.lemma = ? AND x.language_code = ?', [w, lang]);
    for (final r in rows) {
      final cells = [
        for (final c in r.keys)
          if (c != 'source_record_id') '$c=${r[c]}'.replaceAll('\n', ' '),
      ];
      final s = cells.join(' ');
      stdout.writeln('  ${s.length > 400 ? s.substring(0, 400) : s}');
    }
    final parts = w.toLowerCase().split(' ');
    stdout.writeln('  zipf ${[for (final p in parts) '$p=${table[p]}'].join(' ')}');
    final needle = w.toLowerCase();
    var n = 0;
    for (final l in lines) {
      if (l.toLowerCase().contains(needle)) n++;
    }
    stdout.writeln('  sentences containing: $n');
  }
  db.dispose();
}
