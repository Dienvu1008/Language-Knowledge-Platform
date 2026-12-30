// Golden check of phrasal verbs (Quick Lookup L9b, ADR 0018) on the real
// packs. Runs only when LKP_REAL_PACKS points to a directory with
// knowledge_en-core_<version>.sqlite (and, for the German line,
// knowledge_de-core_<version>.sqlite); normal CI skips it.
//
//   $env:LKP_REAL_PACKS = 'C:\Users\Dienv\lkp-data\packs-2026.12.18'
//   dart test test/phrasal_verb_golden_test.dart
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:test/test.dart';

/// (language, sentence, tapped token, expected first candidate, its kind,
/// expected phrase or null).
const golden = <(String, String, String, String, String, String?)>[
  // Quick Lookup A-03 #5: the token "looked" stays; "look up" comes first
  // and "look" (inflectedForm) stays within the first three.
  ('en', 'I looked up the word in a dictionary.', 'looked', 'look up',
      'multiword', 'looked up'),
  ('en', 'I looked up the word in a dictionary.', 'up', 'look up',
      'multiword', 'looked up'),
  ('en', 'He gave up smoking last year.', 'gave', 'give up', 'multiword',
      'gave up'),
  ('en', 'He gave up smoking last year.', 'up', 'give up', 'multiword',
      'gave up'),
  ('en', 'She picked it up from the floor.', 'picked', 'pick up',
      'multiword', 'picked it up'),
  ('en', 'She picked it up from the floor.', 'up from', 'pick up',
      'multiword', 'picked it up'),
  ('en', 'I looked it up online.', 'looked', 'look up', 'multiword',
      'looked it up'),
  ('en', 'They are looking forward to the trip.', 'looking',
      'look forward to', 'multiword', 'looking forward to'),
  ('en', 'We took care of the garden.', 'took', 'take care of', 'multiword',
      'took care of'),
  // Unchanged: no particle (L9a), a base-form phrase token, other words.
  ('en', 'She looked tired after work.', 'looked', 'look', 'inflectedForm',
      null),
  ('en', 'He decided to give up smoking last year.', 'give up', 'give up',
      'exactLemma', null),
  ('en', 'The children are playing outside.', 'children', 'child',
      'inflectedForm', null),
  ('en', 'The bank of the river was muddy.', 'bank', 'bank', 'exactLemma',
      null),
  ('de', 'Die Kinder spielen im Garten.', 'Kinder', 'Kind', 'inflectedForm',
      null),
  ('de', 'Ich rufe dich morgen an.', 'rufe', 'anrufen', 'separableVerb',
      null),
];

void main() {
  final dir = Platform.environment['LKP_REAL_PACKS'];
  File? pack(String id) {
    if (dir == null || !Directory(dir).existsSync()) return null;
    for (final f in Directory(dir).listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (name.startsWith('knowledge_${id}_') && name.endsWith('.sqlite')) {
        return f;
      }
    }
    return null;
  }

  final enCore = pack('en-core');
  final deCore = pack('de-core');
  final skip = enCore == null ? 'LKP_REAL_PACKS with en-core not set' : null;
  late LexiconSdk sdk;

  setUpAll(() async {
    if (skip != null) return;
    sdk = (await LexiconSdkBuilder()
            .openPacks(packs: [enCore!, if (deCore != null) deCore]))
        .valueOrNull!;
  });
  tearDownAll(() async {
    if (skip == null) await sdk.close();
  });

  test('phrasal verbs with an inflected verb, and unchanged cases', () async {
    final misses = <String>[];
    for (final (tag, text, word, lemma, kind, phrase) in golden) {
      if (tag == 'de' && deCore == null) continue;
      final lang = LanguageCode(tag);
      final tokens = (await sdk.tokenize(text, lang)).valueOrNull!;
      final token = tokens.where((t) => t.text == word).firstOrNull;
      if (token == null) {
        misses.add('$tag "$text": no token "$word" in '
            '${[for (final t in tokens) t.text]}');
        continue;
      }
      final r = (await sdk.lookupToken(
              token,
              text,
              lang,
              LookupContext(
                  token: token,
                  surroundingText: text,
                  sourceLanguage: lang,
                  kind: LookupContextKind.example)))
          .valueOrNull!;
      final first = r.candidates.first;
      final got = '${first.lexeme.lemma}/${first.matchKind.name} '
          'phrase ${r.phrase?.text}';
      if (first.lexeme.lemma != lemma ||
          first.matchKind.name != kind ||
          r.phrase?.text != phrase) {
        misses.add('$tag "$word" in "$text": got $got, '
            'expected $lemma/$kind phrase $phrase');
      }
    }
    expect(misses, isEmpty, reason: misses.join('\n'));
  }, skip: skip);

  test('Quick Lookup A-03 #5 still holds: "look" within the first three',
      () async {
    const text = 'I looked up the word in a dictionary.';
    final en = LanguageCode('en');
    final token = (await sdk.tokenize(text, en))
        .valueOrNull!
        .firstWhere((t) => t.text == 'looked');
    final r = (await sdk.lookupToken(
            token,
            text,
            en,
            LookupContext(
                token: token,
                surroundingText: text,
                sourceLanguage: en,
                kind: LookupContextKind.example)))
        .valueOrNull!;
    final top = r.candidates.take(3).toList();
    expect(
        top.any((c) =>
            c.lexeme.lemma == 'look' &&
            c.matchKind == LookupMatchKind.inflectedForm),
        isTrue,
        reason: [for (final c in top) '${c.lexeme.lemma}/${c.matchKind.name}']
            .join(', '));
  }, skip: skip);
}
