// Size of every table and index of a Knowledge_Database file
// (vocabulary-selection task 1.1, Requirement 5.2), and the bytes per column
// of `source_record` for decision D9.
//
// Uses SQLite's `dbstat` virtual table when it is compiled in; otherwise
// estimates each table from the lengths of its column values (indexes are
// then not reported).
//
// Usage: dart run tool/size_report.dart <file.sqlite>...
import 'dart:io';

import 'package:sqlite3/sqlite3.dart' as sqlite;

String _mb(num bytes) => '${(bytes / 1048576).toStringAsFixed(1)} MiB';

void _report(String path) {
  final db = sqlite.sqlite3.open(path, mode: sqlite.OpenMode.readOnly);
  try {
    final size = File(path).lengthSync();
    stdout.writeln('== ${File(path).uri.pathSegments.last}: ${_mb(size)}');
    final sw = Stopwatch()..start();
    List<(String, int)> rows;
    var exact = true;
    try {
      rows = [
        for (final r in db.select('SELECT name, sum(pgsize) FROM dbstat '
            'GROUP BY name ORDER BY 2 DESC'))
          (r.columnAt(0) as String, r.columnAt(1) as int),
      ];
    } on sqlite.SqliteException {
      exact = false;
      rows = [];
      for (final t in db.select("SELECT name FROM sqlite_master WHERE type = "
          "'table' AND name NOT LIKE 'sqlite_%' AND sql NOT LIKE "
          "'CREATE VIRTUAL%'")) {
        final table = t.columnAt(0) as String;
        final cols = [
          for (final c in db.select('PRAGMA table_info($table)'))
            'coalesce(length(CAST("${c['name']}" AS BLOB)), 1)',
        ];
        if (cols.isEmpty) continue;
        final bytes = db
            .select('SELECT coalesce(sum(${cols.join(' + ')}), 0) '
                'FROM "$table"')
            .first
            .columnAt(0) as int;
        rows.add((table, bytes));
      }
      rows.sort((a, b) => b.$2.compareTo(a.$2));
    }
    stdout.writeln(exact
        ? 'object\tbytes\tshare (dbstat, ${sw.elapsed.inSeconds} s)'
        : 'table\tvalue bytes\tshare (estimate: no dbstat, '
            'indexes not counted, ${sw.elapsed.inSeconds} s)');
    for (final (name, bytes) in rows) {
      stdout.writeln('$name\t${_mb(bytes)}\t'
          '${(100 * bytes / size).toStringAsFixed(1)}%');
    }

    final hasSources = db.select("SELECT 1 FROM sqlite_master WHERE "
        "name = 'source_record'").isNotEmpty;
    if (hasSources) {
      stdout.writeln('-- source_record value bytes per column');
      for (final c in db.select('PRAGMA table_info(source_record)')) {
        final name = c['name'] as String;
        final r = db
            .select('SELECT coalesce(sum(length(CAST("$name" AS BLOB))), 0), '
                'count(DISTINCT "$name") FROM source_record')
            .first;
        stdout.writeln('$name\t${_mb(r.columnAt(0) as int)}\t'
            '${r.columnAt(1)} distinct');
      }
    }
    stdout.writeln('(${sw.elapsed.inSeconds} s)');
  } finally {
    db.dispose();
  }
}

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/size_report.dart <file.sqlite>...');
    exitCode = 64;
    return;
  }
  for (final a in args) {
    _report(a);
  }
}
