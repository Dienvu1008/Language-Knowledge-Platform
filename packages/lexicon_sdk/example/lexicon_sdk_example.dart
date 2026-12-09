// Basic use of the Language Knowledge Platform SDK against the published
// English-Vietnamese Dataset_Release.
//
//   dart run example/download_release.dart   # once, ~1.3 GB download
//   dart run example/lexicon_sdk_example.dart [--db <knowledge_*.sqlite>]
//
// Every SDK call returns a Result: Success(value) or Failure(error). The SDK
// never throws for expected failures such as a missing file or an
// unavailable capability.
// Examples print to the console.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'src/example_support.dart';

Future<void> main(List<String> args) async {
  stdout.encoding = utf8;
  final en = LanguageCode('en');
  final vi = LanguageCode('vi');

  // 1. Open the SDK. The Knowledge_Database is opened read-only; the
  //    User_Database (saved words, history) is created and migrated here.
  final userDb = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}lkp_example_user.sqlite');
  final sdk = await openSdk(locateDatabase(args), user: userDb);
  print(attributionNotice);
  print('Capabilities: ${{
    for (final e in sdk.capabilities.entries) e.key.name: e.value.name,
  }}\n');

  // 2. Search. Exact headwords rank first; queries without diacritics match
  //    Vietnamese words ("nguoi" finds "người"), and typos get suggestions.
  for (final query in ['house', 'nguoi', 'dictonary']) {
    final watch = Stopwatch()..start();
    final hits =
        orElse(await sdk.search(query, limit: 5), const <SearchResult>[]);
    print('search "$query" (${watch.elapsedMilliseconds} ms):');
    for (final h in hits) {
      print('  ${h.headword} [${h.languageCode.tag}, ${h.matchKind.name}, '
          '${h.matchedField.name}] ${_short(h.gloss)}');
    }
  }

  // 3. Autocomplete, restricted to Vietnamese headwords.
  final suggestions = orElse(
      await sdk.autocomplete('xe', sourceLanguage: vi, limit: 8),
      const <String>[]);
  print('\nautocomplete "xe" (vi): ${suggestions.join(', ')}\n');

  // 4. A full entry: senses from both Wiktionary editions are merged into one
  //    lexeme, so "house" shows English glosses and Vietnamese glosses.
  final house = orElse(await sdk.search('house', sourceLanguage: en, limit: 5),
      const <SearchResult>[]);
  final noun =
      house.firstWhere((h) => h.headword == 'house', orElse: () => house.first);
  await printEntry(sdk, noun.lexemeId, maxSenses: 3);

  // 5. Interactive lookup: tokenize a sentence and look up a tapped word in
  //    its context. Multiword expressions are kept as one token.
  const sentence = 'She ran to the bank of the river.';
  final tokens = orElse(await sdk.tokenize(sentence, en), const <Token>[]);
  print('\ntokens: ${tokens.map((t) => t.text).join(' | ')}');
  final bank = tokens.firstWhere((t) => t.text == 'bank');
  final lookup = orElse<LookupResult?>(
      await sdk.lookupToken(
        bank,
        sentence,
        en,
        LookupContext(
          token: bank,
          surroundingText: sentence,
          sourceLanguage: en,
          kind: LookupContextKind.example,
        ),
      ),
      null);
  if (lookup != null) {
    print('lookup "bank": ${lookup.candidates.length} candidate(s), '
        'ambiguous: ${lookup.isAmbiguous}');
    final best = lookup.candidates.first;
    print('  best: ${best.lexeme.lemma} (${best.lexeme.partOfSpeech}, '
        '${best.matchKind.name}): ${_short(best.senses.first.definitionText)}');
  }

  // 6. Save the first sense to the user's vocabulary and record the lookup.
  final senses =
      orElse(await sdk.knowledge.getSenses(noun.lexemeId), const <WordSense>[]);
  if (senses.isNotEmpty) {
    final saved = orElse<SavedVocabularyItem?>(
        await sdk.learning.saveWordSense(senses.first.id), null);
    final all = orElse(
        await sdk.learning.listSavedItems(), const <SavedVocabularyItem>[]);
    print(
        '\nsaved "${saved?.headwordSnapshot}"; vocabulary size: ${all.length}');
  }

  await sdk.close();
  if (userDb.existsSync()) userDb.deleteSync();
}

String _short(String text) =>
    text.length <= 70 ? text : '${text.substring(0, 67)}...';
