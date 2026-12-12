// Search, autocomplete and lookup latency with a private user dictionary
// (user-dictionary Requirement 7.2): the 100,000-Lexeme pack fixture plus
// 10,000 User_Entries, each with a sense and a translation.
//
//   dart run benchmark/bin/user_dictionary_benchmark.dart [--smoke] [--out=file.md]
//
// --smoke: tiny datasets, every operation once, no timing assertions (CI).
// The exit code never depends on timing; a missed target is reported.
import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:lexicon_search/lexicon_search.dart';

import '../src/common.dart';
import '../src/fixture.dart';

/// User_Entries in the full run (Requirement 7.2).
const int fullUserEntries = 10000;
const int smokeUserEntries = 50;

/// Lemma of the [i]-th User_Entry: made-up words that do not collide with
/// the fixture's lemmas.
String userLemma(int i) => 'qx${i.toRadixString(36)}word';

Future<void> main(List<String> args) async {
  final smoke = args.contains('--smoke');
  final size = smoke ? smokeDatasetSize : fullDatasetSize;
  final userCount = smoke ? smokeUserEntries : fullUserEntries;

  stdout.writeln('Generating $size-Lexeme fixture...');
  final fixture = await buildFixture(size);
  final db = fixture.openReadOnly();
  final tmp = Directory.systemTemp.createTempSync('lkp_user_bench_');
  final udb = (await UserDatabaseMigrator()
          .open(File('${tmp.path}${Platform.pathSeparator}user.sqlite')))
      .valueOrNull!;
  try {
    final repos = switch (await KnowledgeRepositories.fromDatabase(db)) {
      Success(:final value) => value,
      Failure(:final error) => throw StateError(error.message),
    };
    final store = UserDictionaryStore(
      db: udb,
      text: const UserTextRules(normalize: normalizeQuery, fold: foldDiacritics),
      hostLexemes: repos.lexemes,
      hostSenses: repos.wordSenses,
    );
    stdout.writeln('Writing $userCount User_Entries...');
    final gen = Stopwatch()..start();
    await udb.transaction(() async {
      for (var i = 0; i < userCount; i++) {
        final e = (await store.createEntry(
                lemma: userLemma(i), languageCode: 'en', partOfSpeech: 'noun'))
            .valueOrNull!;
        final s = (await store.addSense(e.id,
                definition: 'my meaning number $i',
                definitionLanguageCode: 'en'))
            .valueOrNull!;
        await store.addTranslation(s.id,
            text: 'nghĩa riêng $i', targetLanguageCode: 'vi');
      }
    });
    stdout.writeln('User entries ready in ${gen.elapsed.inSeconds}s.');

    final layered = LayeredRepositories(
      user: store,
      lexemes: repos.lexemes,
      wordSenses: repos.wordSenses,
      translations: repos.translations,
      pronunciations: repos.pronunciations,
      examples: repos.examples,
      wordRelations: repos.wordRelations,
    );
    final search = MultiPackSearchEngine([
      KnowledgeSearchEngine(db),
      UserDictionarySearchEngine(udb,
          hostSenses: repos.wordSenses, hostLexemes: repos.lexemes),
    ], preferred: 1);
    final en = LanguageCode('en');
    final strategies = LanguageStrategyRegistry();
    registerBuiltInStrategies(strategies,
        englishLookup: multiwordLookupFromSet(const {}));
    final lookup = DefaultLookupEngine(
        strategies: strategies,
        lexemes: layered.lexemes,
        senses: layered.wordSenses);

    final count = smoke ? 20 : 400;
    final searchOps = <Future<void> Function()>[];
    final autoOps = <Future<void> Function()>[];
    final lookupOps = <Future<void> Function()>[];
    LookupContext ctx(Token t, String s) => LookupContext(
        token: t,
        surroundingText: s,
        sourceLanguage: en,
        kind: LookupContextKind.definition);
    for (var k = 0; k < count; k++) {
      final i = (k * 7919 + 13) % size;
      final u = (k * 104729 + 7) % userCount;
      final lemma = lemmaOf(i);
      final mine = userLemma(u);
      searchOps
        ..add(() => search.search(lemma, sourceLanguage: en))
        ..add(() => search.search(mine, sourceLanguage: en))
        ..add(() => search.search(mine.substring(0, 4), sourceLanguage: en))
        ..add(() => search.search('nghia rieng $u'))
        ..add(() => search.search('meaning number $u'));
      for (final n in [1, 2, 3, 4]) {
        autoOps
          ..add(() => search.autocomplete(mine.substring(0, n),
              sourceLanguage: en))
          ..add(() => search.autocomplete(
              plainLemma(i).substring(0, n.clamp(1, plainLemma(i).length)),
              sourceLanguage: en));
      }
      for (final word in [lemma, mine]) {
        final sentence = 'the $word is here';
        final start = sentence.indexOf(word);
        final token = Token(
            text: word, start: start, end: start + word.length, language: en);
        lookupOps.add(() async {
          final r = await lookup.lookupToken(
              token, sentence, en, ctx(token, sentence));
          if (!smoke && r.isNotFound) throw StateError('lookup missed $word');
        });
      }
    }

    final benches = [
      (LatencyBench('search with user dictionary', searchOps), searchTargetMs),
      (LatencyBench('autocomplete with user dictionary', autoOps),
          searchTargetMs),
      (LatencyBench('lookup with user dictionary', lookupOps), lookupTargetMs),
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
      title: 'Search, autocomplete and lookup with a user dictionary',
      datasetSize: size,
      rows: rows,
      notes: 'Fixture: $size English Lexemes in one pack plus $userCount '
          'User_Entries (one sense and one vi translation each) in a file '
          'User_Database. Searches mix pack headwords, user headwords and '
          'prefixes, user translations and user definitions; lookups mix '
          'pack and user words. Targets: user-dictionary Requirement 7.2 '
          '(Requirements 5.12 and 6.12).',
    );
    stdout.writeln(report);
    final out = outPath(args);
    if (out != null) {
      File(out)
        ..createSync(recursive: true)
        ..writeAsStringSync(report);
    }
  } finally {
    await udb.close();
    await db.close();
    fixture.dispose();
    tmp.deleteSync(recursive: true);
  }
}
