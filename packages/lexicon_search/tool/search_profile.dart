// Times every SQL statement of KnowledgeSearchEngine.search on real packs,
// to find which query path is slow (release-readiness: phone search).
//
//   dart run tool/search_profile.dart <lang> <pack.sqlite>... -- <query>...
//
// Each pack is opened read-only on its own, as the SDK does (one engine per
// pack). Every query runs once to warm the cache, then once measured; the
// statements of the measured run are listed with their time, and the plan
// (EXPLAIN QUERY PLAN) of each statement slower than 10 ms.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_search/lexicon_search.dart';
import 'package:sqlite3/sqlite3.dart' as s3;

final class _Timing extends QueryInterceptor {
  final log = <(String, List<Object?>, double)>[];
  bool on = false;

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) async {
    final sw = Stopwatch()..start();
    final r = await executor.runSelect(statement, args);
    if (on) log.add((statement, args, sw.elapsedMicroseconds / 1000));
    return r;
  }
}

String _label(String sql) {
  if (sql.contains('translation_fts')) return 'translations (FTS)';
  if (sql.contains('definition_fts')) return 'definitions (FTS)';
  if (sql.contains('lemma_trigram')) return 'fuzzy trigrams (FTS)';
  if (sql.contains('folded_lemma IN')) return 'fuzzy one-edit IN';
  if (sql.contains("f.kind = 'traditional'")) return 'traditional';
  if (sql.contains('ORDER BY CASE')) return 'headwords';
  return sql.length > 50 ? sql.substring(0, 50) : sql;
}

Future<void> main(List<String> args) async {
  final sep = args.indexOf('--');
  if (args.length < 3 || sep < 2) {
    stderr.writeln('usage: search_profile.dart <lang> <pack>... -- <query>...');
    exit(64);
  }
  final language = LanguageCode(args.first);
  final packs = args.sublist(1, sep);
  final queries = args.sublist(sep + 1);
  for (final path in packs) {
    final timing = _Timing();
    final raw = s3.sqlite3.open(path, mode: s3.OpenMode.readOnly);
    final db = KnowledgeDatabase(NativeDatabase.opened(raw).interceptWith(timing));
    final engine = KnowledgeSearchEngine(db);
    stdout.writeln('\n## ${File(path).uri.pathSegments.last}');
    for (final q in queries) {
      await engine.search(q, sourceLanguage: language);
      timing
        ..log.clear()
        ..on = true;
      final sw = Stopwatch()..start();
      final results = await engine.search(q, sourceLanguage: language);
      final total = sw.elapsedMicroseconds / 1000;
      timing.on = false;
      stdout.writeln('\n"$q": ${total.toStringAsFixed(1)} ms, '
          '${results.length} results');
      for (final (sql, vars, ms) in timing.log) {
        stdout.writeln('  ${ms.toStringAsFixed(1).padLeft(7)} ms  ${_label(sql)}');
        if (ms > 10) {
          final plan = raw.select('EXPLAIN QUERY PLAN $sql', vars);
          for (final row in plan) {
            stdout.writeln('             | ${row['detail']}');
          }
        }
      }
    }
    await db.close();
  }
}
