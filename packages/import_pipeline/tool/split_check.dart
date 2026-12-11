// Checks a split against its full release (language-packs task 9.1): per
// table, the row count of the release, the row counts of the packs, and the
// rows missing from or added to the union of the packs (all zero for a
// lossless split).
//
// Usage: dart run tool/split_check.dart <full.sqlite> <pack.sqlite>...
import 'dart:io';

import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

int _count(String file, String table) {
  final db = sqlite.sqlite3.open(file, mode: sqlite.OpenMode.readOnly);
  try {
    final has = db.select("SELECT 1 FROM sqlite_master WHERE type = 'table' "
        'AND name = ?', [table]).isNotEmpty;
    return has
        ? db.select('SELECT count(*) FROM $table').first.columnAt(0) as int
        : 0;
  } finally {
    db.dispose();
  }
}

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln('Usage: dart run tool/split_check.dart <full.sqlite> '
        '<pack.sqlite>...');
    exitCode = 64;
    return;
  }
  // --selection <tiers.tsv>: compare with the release restricted to the
  // selected lexemes (vocabulary-selection Requirement 3.4).
  final rest = List.of(args);
  File? selection;
  final si = rest.indexOf('--selection');
  if (si >= 0 && si + 1 < rest.length) {
    selection = File(rest[si + 1]);
    rest.removeRange(si, si + 2);
  }
  final release = rest.first;
  final packs = rest.sublist(1);
  final sw = Stopwatch()..start();
  stdout.writeln('table\trelease\t${packs.map((p) => File(p).uri.pathSegments.last).join('\t')}');
  for (final t in splitTables) {
    stdout.writeln('$t\t${_count(release, t)}\t'
        '${[for (final p in packs) _count(p, t)].join('\t')}');
  }
  stdout.writeln('counts done in ${sw.elapsed.inSeconds} s');
  // Source records no row points at are not copied into any pack; list them
  // and compare the referenced ones only.
  final unreferenced = unreferencedSourceRecords(File(release));
  final total = unreferenced.values.fold(0, (a, b) => a + b);
  stdout.writeln('unreferenced source_record rows in the release: $total '
      '$unreferenced (${sw.elapsed.inSeconds} s)');
  final diff = compareSplit(File(release), [for (final p in packs) File(p)],
      referencedSourceRecordsOnly: true, selection: selection);
  var ok = true;
  for (final e in diff.entries) {
    stdout.writeln('${e.key}\tmissing ${e.value.missing}\textra ${e.value.extra}');
    ok &= e.value.missing == 0 && e.value.extra == 0;
  }
  stdout.writeln('${ok ? 'LOSSLESS' : 'NOT LOSSLESS'} '
      '(${sw.elapsed.inSeconds} s)');
  exitCode = ok ? 0 : 1;
}
