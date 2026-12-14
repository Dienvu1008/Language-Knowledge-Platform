// Shows a few rows of one table that are in the old pack and not in the
// new one, next to the new row with the same key when there is one.
//
// Usage: dart run tool/diff_rows.dart <old> <new> <table> <key column> [n]
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

void main(List<String> args) {
  if (args.length < 4) {
    stderr.writeln('Usage: dart run tool/diff_rows.dart <old> <new> <table> '
        '<key column> [n]');
    exitCode = 64;
    return;
  }
  final table = args[2], key = args[3];
  final n = args.length > 4 ? int.parse(args[4]) : 5;
  final db = sqlite3.open(args[1], mode: OpenMode.readOnly);
  try {
    db.execute("ATTACH DATABASE '${args[0].replaceAll("'", "''")}' AS old");
    // As in compare_packs: import_timestamp changes with every release.
    final cols = [
      for (final r in db.select('PRAGMA main.table_info("$table")'))
        if (r['name'] != 'import_timestamp') '"${r['name']}"',
    ].join(', ');
    final rows = db.select('SELECT $cols FROM old."$table" EXCEPT '
        'SELECT $cols FROM main."$table" LIMIT ?', [n]);
    for (final r in rows) {
      stdout.writeln('old: $r');
      final now = db.select('SELECT * FROM main."$table" WHERE "$key" = ?',
          [r[key]]);
      stdout.writeln(now.isEmpty ? 'new: (none)' : 'new: ${now.first}');
    }
  } finally {
    db.dispose();
  }
}
