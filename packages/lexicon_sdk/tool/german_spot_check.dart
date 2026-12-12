// German spot check over a Pack_Set (german-language task 5): lookup of
// compounds and separable verbs, translations by language with indirect
// ones through English, and lookup latency.
//
// Usage: dart run tool/german_spot_check.dart <pack.sqlite>...
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

final _de = LanguageCode('de');
final _display = [LanguageCode('vi'), LanguageCode('en')];

/// (sentence, tapped word).
const _lookups = [
  ('Das Haus ist alt.', 'Haus'),
  ('Die Haustür ist zu.', 'Haustür'),
  ('Er sitzt im Arbeitszimmer.', 'Arbeitszimmer'),
  ('Ich rufe dich morgen an.', 'rufe'),
  ('Ich rufe dich morgen an.', 'an'),
  ('Wir warten an der Straßenbahnhaltestelle.', 'Straßenbahnhaltestelle'),
  ('Sie fängt heute an, weil es spät ist.', 'fängt'),
  ('Ich denke an dich.', 'an'),
];

Future<LookupResult> _look(LexiconSdk sdk, String text, String word) async {
  final start = text.indexOf(word);
  final token = Token(
      text: word, start: start, end: start + word.length, language: _de);
  return (await sdk.lookupToken(
          token,
          text,
          _de,
          LookupContext(
              token: token,
              surroundingText: text,
              sourceLanguage: _de,
              kind: LookupContextKind.example)))
      .valueOrNull!;
}

Future<void> _translations(LexiconSdk sdk, Lexeme l) async {
  final entries = (await sdk.knowledge
          .getTranslationsByLanguage(l.id, languages: _display))
      .valueOrNull!;
  final byLanguage = <String, List<String>>{};
  for (final e in entries) {
    (byLanguage[e.language.tag] ??= []).add(e.isIndirect
        ? '${e.translation.targetText} (via "${e.viaSense!.definitionText}")'
        : e.translation.targetText);
  }
  for (final MapEntry(:key, :value) in byLanguage.entries) {
    stdout.writeln('      $key: ${value.take(6).join(' | ')}'
        '${value.length > 6 ? ' (+${value.length - 6})' : ''}');
  }
  if (byLanguage.isEmpty) stdout.writeln('      (no translations)');
}

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/german_spot_check.dart <pack.sqlite>...');
    exitCode = 64;
    return;
  }
  var sw = Stopwatch()..start();
  final sdk = (await LexiconSdkBuilder()
          .openPacks(packs: [for (final p in args) File(p)]))
      .valueOrNull!;
  stdout.writeln('open packs ${sdk.packs.map((p) => p.packId).join(',')}: '
      '${sw.elapsedMilliseconds} ms');

  for (final (text, word) in _lookups) {
    final r = await _look(sdk, text, word);
    stdout.writeln('"$text" [$word]: '
        '${r.compound == null ? '' : 'compound ${r.compound!.parts.join('+')} '}'
        '${r.candidates.length} candidates');
    for (final c in r.candidates.take(4)) {
      stdout.writeln('    ${c.matchKind.name} ${c.lexeme.lemma} '
          '(${c.lexeme.partOfSpeech}) senses ${c.senses.length}: '
          '${c.senses.isEmpty ? '' : c.senses.first.definitionText}');
      await _translations(sdk, c.lexeme);
    }
  }

  // Latency: every lookup above 20 times.
  final times = <int>[];
  for (var i = 0; i < 20; i++) {
    for (final (text, word) in _lookups) {
      sw = Stopwatch()..start();
      await _look(sdk, text, word);
      times.add(sw.elapsedMicroseconds);
    }
  }
  times.sort();
  String ms(int us) => (us / 1000).toStringAsFixed(1);
  stdout.writeln('lookup n=${times.length} p50 ${ms(times[times.length ~/ 2])} '
      'ms p95 ${ms(times[(times.length * 95) ~/ 100])} ms '
      'max ${ms(times.last)} ms');

  final translationTimes = <int>[];
  final haus = (await sdk.knowledge.findLexemesByLemma('Haus',
          languageCode: _de))
      .valueOrNull!;
  for (var i = 0; i < 20; i++) {
    for (final l in haus) {
      sw = Stopwatch()..start();
      await sdk.knowledge.getTranslationsByLanguage(l.id, languages: _display);
      translationTimes.add(sw.elapsedMicroseconds);
    }
  }
  translationTimes.sort();
  if (translationTimes.isNotEmpty) {
    stdout.writeln('translations by language n=${translationTimes.length} '
        'p95 ${ms(translationTimes[(translationTimes.length * 95) ~/ 100])} ms');
  }
  await sdk.close();
}
