// Compares two packs table by table (german-language task 5): rows only in
// the old pack, rows only in the new one, and for the new translation and
// sentence rows the languages they involve. `pack_info`, `dataset_release`,
// FTS shadow tables and `import_timestamp` columns are left out, since they
// change with every release.
//
// Usage: dart run tool/compare_packs.dart <old.sqlite> <new.sqlite>
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

const _skipTables = {'pack_info', 'dataset_release'};
const _skipColumns = {'import_timestamp'};

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('Usage: dart run tool/compare_packs.dart <old> <new>');
    exitCode = 64;
    return;
  }
  final db = sqlite3.open(args[1], mode: OpenMode.readOnly);
  try {
    db.execute("ATTACH DATABASE '${args[0].replaceAll("'", "''")}' AS old");
    List<String> tables(String schema) => [
          for (final r in db.select(
              "SELECT name FROM $schema.sqlite_master WHERE type = 'table' "
              "AND name NOT LIKE 'sqlite_%' ORDER BY name"))
            r['name'] as String,
        ];
    final oldTables = tables('old').toSet();
    final newTables = tables('main').toSet();
    for (final t in {...oldTables, ...newTables}.toList()..sort()) {
      if (_skipTables.contains(t)) continue;
      if (!oldTables.contains(t) || !newTables.contains(t)) {
        stdout.writeln('$t: only in ${oldTables.contains(t) ? 'old' : 'new'}');
        continue;
      }
      // FTS5 virtual tables and their shadow tables mirror the base tables.
      final sql = db.select(
          "SELECT sql FROM main.sqlite_master WHERE name = ?", [t]).first['sql']
          as String?;
      if (sql == null ||
          sql.contains('VIRTUAL TABLE') ||
          RegExp(r'_(data|idx|content|docsize|config)$').hasMatch(t)) {
        continue;
      }
      final cols = [
        for (final r in db.select('PRAGMA main.table_info("$t")'))
          if (!_skipColumns.contains(r['name'])) '"${r['name']}"',
      ].join(', ');
      int count(String a, String b) => db.select(
              'SELECT count(*) AS c FROM (SELECT $cols FROM $a."$t" '
              'EXCEPT SELECT $cols FROM $b."$t")')
          .first['c'] as int;
      final removed = count('old', 'main');
      final added = count('main', 'old');
      final total = db.select('SELECT count(*) AS c FROM main."$t"').first['c'];
      stdout.writeln('$t: rows $total, removed $removed, added $added');
      if (added > 0 && t == 'translation') {
        for (final r in db.select(
            'SELECT target_language_code AS l, count(*) AS c FROM '
            '(SELECT $cols FROM main.translation EXCEPT '
            'SELECT $cols FROM old.translation) GROUP BY l ORDER BY l')) {
          stdout.writeln('  added into ${r['l']}: ${r['c']}');
        }
      }
      if (added > 0 && t == 'example_sentence') {
        for (final r in db.select(
            'SELECT language_code AS l, count(*) AS c FROM '
            '(SELECT $cols FROM main.example_sentence EXCEPT '
            'SELECT $cols FROM old.example_sentence) GROUP BY l ORDER BY l')) {
          stdout.writeln('  added in ${r['l']}: ${r['c']}');
        }
      }
    }
  } finally {
    db.dispose();
  }
}
