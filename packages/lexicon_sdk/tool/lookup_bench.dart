// Times LexiconSdk.lookupToken on real packs and prints the first
// candidates of every word, for the phrasal-verb change (Quick Lookup L9b).
//
//   dart run tool/lookup_bench.dart <pack.sqlite>... [--passes 5]
//
// Each sentence below is tokenized as the SDK does; every word token is
// looked up once to warm up, then [passes] times measured. Prints p50 and
// p95 over all measured calls, and per token the first three candidates
// (`lemma/kind`) and the phrase span, when the result has one.
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

const sentences = <(String, String)>[
  ('en', 'I looked up the word in a dictionary.'),
  ('en', 'He gave up smoking last year.'),
  ('en', 'He decided to give up smoking last year.'),
  ('en', 'She picked it up from the floor.'),
  ('en', 'I looked it up online.'),
  ('en', 'She looked tired after work.'),
  ('en', 'They are looking forward to the trip.'),
  ('en', 'We took care of the garden.'),
  ('en', 'She ran out of patience.'),
  ('en', 'The bank of the river was muddy.'),
  ('en', 'The children are playing outside.'),
  ('de', 'Die Kinder spielen im Garten.'),
  ('de', 'Ich rufe dich morgen an.'),
];

Future<void> main(List<String> args) async {
  final passesAt = args.indexOf('--passes');
  final passes = passesAt >= 0 ? int.parse(args[passesAt + 1]) : 5;
  final packs = [
    for (final a in args)
      if (a.endsWith('.sqlite')) File(a),
  ];
  final open = Stopwatch()..start();
  final sdk = switch (await LexiconSdkBuilder().openPacks(packs: packs)) {
    Success(:final value) => value,
    Failure(:final error) => throw StateError(error.message),
  };
  stdout.writeln('opened ${packs.length} packs in ${open.elapsedMilliseconds} ms');
  final languages = {for (final p in sdk.packs) p.language?.tag};
  final micros = <int>[];
  for (var pass = 0; pass <= passes; pass++) {
    for (final (tag, text) in sentences) {
      if (!languages.contains(tag)) continue;
      final lang = LanguageCode(tag);
      final tokens = (await sdk.tokenize(text, lang)).valueOrNull!;
      final lines = <String>[];
      for (final t in tokens) {
        if (!RegExp(r'\p{L}', unicode: true).hasMatch(t.text)) continue;
        final ctx = LookupContext(
            token: t,
            surroundingText: text,
            sourceLanguage: lang,
            kind: LookupContextKind.example);
        final sw = Stopwatch()..start();
        final r = (await sdk.lookupToken(t, text, lang, ctx)).valueOrNull!;
        sw.stop();
        if (pass > 0) micros.add(sw.elapsedMicroseconds);
        if (pass == passes) {
          final top = [
            for (final c in r.candidates.take(3))
              '${c.lexeme.lemma}/${c.matchKind.name}',
          ];
          lines.add('  "${t.text}" -> ${top.join(', ')}${_phrase(r)}');
        }
      }
      if (pass == passes) stdout.writeln('$tag "$text"\n${lines.join('\n')}');
    }
  }
  micros.sort();
  double ms(double p) =>
      micros[((p / 100) * micros.length).ceil().clamp(1, micros.length) - 1] /
      1000;
  stdout.writeln('lookupToken over ${micros.length} calls: '
      'p50 ${ms(50).toStringAsFixed(2)} ms, p95 ${ms(95).toStringAsFixed(2)} ms, '
      'max ${(micros.last / 1000).toStringAsFixed(2)} ms');
  await sdk.close();
}

// LookupResult.phrase exists from SDK 0.11; read it dynamically so the tool
// also runs on older code for a baseline.
String _phrase(LookupResult r) {
  try {
    final p = (r as dynamic).phrase as Token?;
    return p == null ? '' : '  [phrase "${p.text}"]';
  } on NoSuchMethodError {
    return '';
  }
}
