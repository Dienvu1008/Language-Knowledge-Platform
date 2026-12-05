// Search, autocomplete and lookup latency benchmark (Requirements 18.9, 5.12,
// 6.12).
//
//   dart run benchmark/bin/search_lookup_benchmark.dart [--smoke] [--out=file.md]
//
// --smoke: tiny dataset, every operation once, no timing assertions (CI).
// Default: 100,000-Lexeme fixture, p95 reported against the 100 ms (search,
// autocomplete) and 50 ms (lookup) targets. The exit code never depends on
// timing; a missed target is reported in the output.
import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:lexicon_search/lexicon_search.dart';

import '../src/common.dart';
import '../src/fixture.dart';

Future<void> main(List<String> args) async {
  final smoke = args.contains('--smoke');
  final size = smoke ? smokeDatasetSize : fullDatasetSize;

  stdout.writeln('Generating $size-Lexeme fixture...');
  final gen = Stopwatch()..start();
  final fixture = await buildFixture(size);
  stdout.writeln('Fixture ready in ${gen.elapsed.inSeconds}s '
      '(${(fixture.file.lengthSync() / 1048576).toStringAsFixed(1)} MiB).');

  final db = fixture.openReadOnly();
  try {
    final repos = switch (await KnowledgeRepositories.fromDatabase(db)) {
      Success(:final value) => value,
      Failure(:final error) => throw StateError(error.message),
    };
    final search = KnowledgeSearchEngine(db);
    final en = LanguageCode('en');
    final strategies = LanguageStrategyRegistry();
    registerBuiltInStrategies(strategies,
        englishLookup: multiwordLookupFromSet(const {}));
    final lookup = DefaultLookupEngine(
        strategies: strategies,
        lexemes: repos.lexemes,
        senses: repos.wordSenses);

    // Deterministic pseudo-random sample of existing Lexemes.
    final count = smoke ? 20 : 400;
    final picks = [for (var k = 0; k < count; k++) (k * 7919 + 13) % size];

    String typo(String s) =>
        s.length < 4 ? '${s}x' : s.replaceRange(1, 3, s.substring(2, 3) + s[1]);

    final searchOps = <Future<void> Function()>[];
    final autoOps = <Future<void> Function()>[];
    final lookupOps = <Future<void> Function()>[];
    for (final i in picks) {
      final lemma = lemmaOf(i);
      final plain = plainLemma(i);
      // Exact headword, prefix, misspelling (fuzzy path), translation text.
      searchOps
        ..add(() => search.search(lemma, sourceLanguage: en))
        ..add(() => search.search(plain.substring(0, plain.length < 3 ? plain.length : 3),
            sourceLanguage: en))
        ..add(() => search.search(typo(plain), sourceLanguage: en))
        ..add(() => search.search('nghia $i'));
      for (final n in [1, 2, 3, 4]) {
        final p = plain.length < n ? plain : plain.substring(0, n);
        autoOps.add(() => search.autocomplete(p, sourceLanguage: en));
      }
      final sentence = 'the $lemma is here';
      final start = sentence.indexOf(lemma);
      final token = Token(
          text: lemma, start: start, end: start + lemma.length, language: en);
      final ctx = LookupContext(
          token: token,
          surroundingText: sentence,
          sourceLanguage: en,
          kind: LookupContextKind.definition);
      lookupOps.add(() async {
        final r = await lookup.lookupToken(token, sentence, en, ctx);
        if (!smoke && r.isNotFound) throw StateError('lookup missed $lemma');
      });
    }
    // A few not-found lookups.
    final missing = Token(text: 'zzzzqq', start: 0, end: 6, language: en);
    lookupOps.add(() => lookup.lookupToken(
        missing,
        'zzzzqq',
        en,
        LookupContext(
            token: missing,
            surroundingText: 'zzzzqq',
            sourceLanguage: en,
            kind: LookupContextKind.definition)));

    final benches = [
      (LatencyBench('search (exact/prefix/fuzzy/translation)', searchOps),
          searchTargetMs),
      (LatencyBench('autocomplete (1-4 char prefixes)', autoOps),
          searchTargetMs),
      (LatencyBench('lookup (lookupToken)', lookupOps), lookupTargetMs),
    ];

    if (smoke) {
      for (final (b, _) in benches) {
        await b.smoke();
        stdout.writeln('smoke ok: ${b.name} (${b.samplesMicros.length} ops)');
      }
      return;
    }

    final rows = <(LatencySummary, int?)>[];
    for (final (b, target) in benches) {
      stdout.writeln('Measuring ${b.name}...');
      rows.add((await b.full(), target));
    }
    final report = renderReport(
      title: 'Search, autocomplete and lookup benchmark',
      datasetSize: size,
      rows: rows,
      notes: 'Fixture: $size English Lexemes, one WordSense and one '
          'vi Translation each, with FTS and trigram rows. Database file '
          'read-only, warm OS cache, single isolate, in-process (no UI). '
          'Targets: Requirements 5.12 (autocomplete/search 100 ms p95) and '
          '6.12 (lookup 50 ms p95).',
    );
    stdout.writeln(report);
    final out = outPath(args);
    if (out != null) {
      File(out)
        ..createSync(recursive: true)
        ..writeAsStringSync(report);
    }
  } finally {
    await db.close();
    fixture.dispose();
  }
}
