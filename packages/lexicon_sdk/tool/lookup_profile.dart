// Times every SQL statement of one German lookup on real packs, the way
// LexiconSdkBuilder sets lookup up (GermanStrategy with the packs'
// multiword headwords, compound and separable-verb support).
//
//   dart run tool/lookup_profile.dart <pack.sqlite>... -- <sentence> <word>...
//
// Each word of the sentence after `--` (the first argument) that is given
// is looked up once to warm the cache and once measured; statements are
// grouped by SQL with their count and total time.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:sqlite3/sqlite3.dart' as s3;

final class _Timing extends QueryInterceptor {
  final log = <(String, double)>[];
  bool on = false;

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) async {
    final sw = Stopwatch()..start();
    final r = await executor.runSelect(statement, args);
    if (on) log.add((statement, sw.elapsedMicroseconds / 1000));
    return r;
  }
}

Future<void> main(List<String> args) async {
  final sep = args.indexOf('--');
  if (sep < 1 || args.length < sep + 3) {
    stderr.writeln('usage: lookup_profile.dart <pack>... -- <sentence> <word>...');
    exit(64);
  }
  final de = LanguageCode('de');
  final timing = _Timing();
  final dbs = [
    for (final p in args.sublist(0, sep))
      KnowledgeDatabase(NativeDatabase.opened(
              s3.sqlite3.open(p, mode: s3.OpenMode.readOnly))
          .interceptWith(timing)),
  ];
  final set = (await KnowledgePackSet.fromDatabases(dbs)).valueOrNull!;
  final plain = GermanStrategy();
  final headwords = {
    for (final l in await set.multiwordLemmas(de, maxWords: plain.maxWords))
      plain.normalize(l),
  };
  final strategies = LanguageStrategyRegistry()
    ..register(de, GermanStrategy(lookup: multiwordLookupFromSet(headwords)));
  final words = await set.singleWordLemmas(de, minLength: 3);
  final engine = DefaultLookupEngine(
    strategies: strategies,
    lexemes: set.lexemes,
    senses: set.wordSenses,
    compoundSupport: {'de': CompoundLookupSupport(isWord: words.contains)},
  );

  final sentence = args[sep + 1];
  final wanted = args.sublist(sep + 2).toSet();
  for (final token in engine.tokenize(sentence, de)) {
    if (!wanted.contains(token.text)) continue;
    final ctx = LookupContext(
        token: token,
        surroundingText: sentence,
        sourceLanguage: de,
        kind: LookupContextKind.example);
    await engine.lookupToken(token, sentence, de, ctx);
    timing
      ..log.clear()
      ..on = true;
    final sw = Stopwatch()..start();
    final r = await engine.lookupToken(token, sentence, de, ctx);
    final total = sw.elapsedMicroseconds / 1000;
    timing.on = false;
    final sql = timing.log.fold<double>(0, (a, e) => a + e.$2);
    stdout.writeln('\n"${token.text}": ${total.toStringAsFixed(1)} ms '
        '(SQL ${sql.toStringAsFixed(1)} ms in ${timing.log.length} '
        'statements), ${r.candidates.length} candidates: '
        '${[for (final c in r.candidates) '${c.lexeme.lemma}/${c.matchKind.name}'].join(', ')}');
    final grouped = <String, (int, double)>{};
    for (final (s, ms) in timing.log) {
      final key = s.replaceAll(RegExp(r'\s+'), ' ');
      final g = grouped[key] ?? (0, 0.0);
      grouped[key] = (g.$1 + 1, g.$2 + ms);
    }
    final rows = grouped.entries.toList()
      ..sort((a, b) => b.value.$2.compareTo(a.value.$2));
    for (final e in rows.take(6)) {
      final s = e.key.length > 110 ? '${e.key.substring(0, 110)}...' : e.key;
      stdout.writeln('  ${e.value.$2.toStringAsFixed(1).padLeft(7)} ms '
          '${'${e.value.$1}x'.padLeft(4)}  $s');
    }
  }
  await set.close();
}
