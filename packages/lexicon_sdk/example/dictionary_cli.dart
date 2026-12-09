// Interactive English-Vietnamese dictionary on the command line, for trying
// search quality and speed on the published Dataset_Release.
//
//   dart run example/dictionary_cli.dart [--db <knowledge_*.sqlite>]
//
// Type a word or phrase in English or Vietnamese (with or without
// diacritics). Commands start with "/"; type /help to list them.
// Examples print to the console.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'src/example_support.dart';

const _help = '''
  <word or phrase>        search, then show the best entries
  /ac <prefix>            autocomplete
  /lookup [en|vi] <text>  tokenize a sentence and look up every word in it
  /lang en|vi|any         restrict searches to English or Vietnamese headwords
  /entries <n>            entries shown per search (default 3)
  /full                   toggle showing every sense (default: 5 per language)
  /bench                  time a fixed set of searches, lookups and autocompletes
  /help                   this list
  /quit                   exit''';

Future<void> main(List<String> args) async {
  stdout.encoding = utf8;
  final file = locateDatabase(args);
  final open = Stopwatch()..start();
  final sdk = await openSdk(file);
  print('Opened ${file.path} in ${open.elapsedMilliseconds} ms.');
  print(attributionNotice);
  print('Type a word, or /help.\n');

  LanguageCode? language;
  var entries = 3;
  var full = false;

  while (true) {
    stdout.write(language == null ? '> ' : '[${language.tag}] > ');
    final line = stdin.readLineSync(encoding: utf8);
    if (line == null) break;
    final input = line.trim();
    if (input.isEmpty) continue;

    if (!input.startsWith('/')) {
      await _search(sdk, input, language, entries, full);
      continue;
    }
    final space = input.indexOf(' ');
    final command = space < 0 ? input : input.substring(0, space);
    final rest = space < 0 ? '' : input.substring(space + 1).trim();
    switch (command) {
      case '/quit' || '/exit' || '/q':
        await sdk.close();
        return;
      case '/help':
        print(_help);
      case '/ac':
        final watch = Stopwatch()..start();
        final r = orElse(
            await sdk.autocomplete(rest, sourceLanguage: language, limit: 12),
            const <String>[]);
        print('${r.join(', ')}  (${_ms(watch)})');
      case '/lookup':
        await _lookup(sdk, rest, language);
      case '/lang':
        language = switch (rest) {
          'en' || 'vi' => LanguageCode(rest),
          _ => null,
        };
        print('Searching ${language?.tag ?? 'all languages'}.');
      case '/entries':
        entries = int.tryParse(rest)?.clamp(1, 20) ?? entries;
        print('Showing $entries entries per search.');
      case '/full':
        full = !full;
        print(full ? 'Showing every sense.' : 'Showing 5 senses per language.');
      case '/bench':
        await _bench(sdk);
      default:
        print('Unknown command. Type /help.');
    }
  }
  await sdk.close();
}

Future<void> _search(LexiconSdk sdk, String query, LanguageCode? language,
    int entries, bool full) async {
  final watch = Stopwatch()..start();
  final hits = orElse(
      await sdk.search(query, sourceLanguage: language, limit: 30),
      const <SearchResult>[]);
  final searchTime = _ms(watch);
  if (hits.isEmpty) {
    print('No result. ($searchTime)\n');
    return;
  }
  final lexemes = distinctLexemes(hits);
  print(
      '${hits.length} matches, ${lexemes.length} entries (search $searchTime)');
  for (final h in lexemes.take(8)) {
    print('  ${h.headword} [${h.languageCode.tag}] '
        '${h.matchKind.name} via ${h.matchedField.name}');
  }
  print('');
  watch.reset();
  for (final h in lexemes.take(entries)) {
    await printEntry(sdk, h.lexemeId, maxSenses: full ? null : 5);
    print('');
  }
  print('(entries loaded in ${_ms(watch)})\n');
}

Future<void> _lookup(
    LexiconSdk sdk, String rest, LanguageCode? language) async {
  var text = rest;
  var lang = language ?? LanguageCode('en');
  final first = rest.split(' ').first;
  if (first == 'en' || first == 'vi') {
    lang = LanguageCode(first);
    text = rest.substring(first.length).trim();
  }
  if (text.isEmpty) {
    print('Usage: /lookup [en|vi] <text>');
    return;
  }
  final watch = Stopwatch()..start();
  final tokens = orElse(await sdk.tokenize(text, lang), const <Token>[]);
  print('${tokens.length} tokens: ${tokens.map((t) => t.text).join(' | ')}');
  for (final token in tokens) {
    final r = orElse<LookupResult?>(
        await sdk.lookupToken(
          token,
          text,
          lang,
          LookupContext(
            token: token,
            surroundingText: text,
            sourceLanguage: lang,
            kind: LookupContextKind.example,
          ),
        ),
        null);
    if (r == null) continue;
    if (r.isNotFound) {
      print('  ${token.text}: not found');
      continue;
    }
    final best = r.candidates.first;
    final gloss =
        best.senses.isEmpty ? '(no gloss)' : best.senses.first.definitionText;
    print(
        '  ${token.text} -> ${best.lexeme.lemma} (${best.lexeme.partOfSpeech}, '
        '${best.matchKind.name}${r.isAmbiguous ? ', ambiguous' : ''}): '
        '${gloss.length > 80 ? '${gloss.substring(0, 77)}...' : gloss}');
  }
  print('(${_ms(watch)})\n');
}

const _benchSearches = [
  'house',
  'run',
  'beautiful',
  'dictionary',
  'thank you',
  'look up',
  'interested in',
  'computer',
  'hous',
  'beautifil',
  'dictonary',
  'hosue',
  'người',
  'nguoi',
  'chạy',
  'chay',
  'xe đạp',
  'xe dap',
  'máy tính',
  'mèo',
  'cảm ơn',
  'cam on',
  'tiếng Việt',
  'bicycle',
  'river bank',
];
const _benchPrefixes = ['ho', 'th', 'a', 'ng', 'chạ', 'xe', 'dic', 'comp'];
const _benchSentences = [
  ('en', 'She ran to the bank of the river and looked up at the sky.'),
  ('vi', 'Tôi đi xe đạp đến trường mỗi buổi sáng.'),
];

Future<void> _bench(LexiconSdk sdk) async {
  Future<List<int>> time(int passes, Future<void> Function() op) async {
    final times = <int>[];
    for (var i = 0; i < passes; i++) {
      final w = Stopwatch()..start();
      await op();
      times.add(w.elapsedMicroseconds);
    }
    return times;
  }

  final search = <int>[];
  final ac = <int>[];
  final lookup = <int>[];
  for (var pass = 0; pass < 3; pass++) {
    for (final q in _benchSearches) {
      search.addAll(await time(1, () => sdk.search(q, limit: 20)));
    }
    for (final p in _benchPrefixes) {
      ac.addAll(await time(1, () => sdk.autocomplete(p, limit: 10)));
    }
    for (final (code, text) in _benchSentences) {
      final lang = LanguageCode(code);
      final tokens = orElse(await sdk.tokenize(text, lang), const <Token>[]);
      for (final t in tokens) {
        lookup.addAll(await time(
            1,
            () => sdk.lookupToken(
                t,
                text,
                lang,
                LookupContext(
                    token: t,
                    surroundingText: text,
                    sourceLanguage: lang,
                    kind: LookupContextKind.example))));
      }
    }
  }
  String stats(String name, List<int> us) {
    final s = [...us]..sort();
    String ms(int v) => '${(v / 1000).toStringAsFixed(1)} ms';
    final p95 = s[((s.length - 1) * 0.95).round()];
    return '$name: ${s.length} calls, median ${ms(s[s.length ~/ 2])}, '
        'p95 ${ms(p95)}, max ${ms(s.last)}';
  }

  print(stats('search      ', search));
  print(stats('autocomplete', ac));
  print(stats('lookup      ', lookup));
  print('(3 passes; the first pass includes reading pages from disk)\n');
}

String _ms(Stopwatch w) => '${w.elapsedMilliseconds} ms';
