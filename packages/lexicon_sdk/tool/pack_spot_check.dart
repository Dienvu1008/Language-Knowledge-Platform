// Spot-checks SDK reads on a full release against its Pack_Set
// (language-packs task 9.1): search headword matches, entries, senses,
// translations and examples for a few words, with timings.
//
// Usage: dart run tool/pack_spot_check.dart <full.sqlite> <pack.sqlite>...
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

const _words = [
  ('house', 'en'), ('run', 'en'), ('look up', 'en'), ('set', 'en'),
  ('nhà', 'vi'), ('xe đạp', 'vi'), ('người', 'vi'), ('chạy', 'vi'),
  ('Haus', 'de'), ('anrufen', 'de'), ('Straßenbahn', 'de'),
];

Future<List<String>> _describe(LexiconSdk sdk, String word, String lang) async {
  final out = <String>[];
  final hits = (await sdk.search(word, sourceLanguage: LanguageCode(lang)))
      .valueOrNull!;
  out.add('hits ${[
    for (final h in hits)
      if (h.matchedField == MatchedField.headword &&
          h.matchKind.index <= MatchKind.prefixFolded.index)
        '${h.matchKind.name}:${h.stableId.value}',
  ].join(',')}');
  final lexemes = (await sdk.knowledge
          .findLexemesByLemma(word, languageCode: LanguageCode(lang)))
      .valueOrNull!;
  for (final l in lexemes.take(3)) {
    final senses = (await sdk.knowledge.getSenses(l.id)).valueOrNull!;
    out.add('${l.id.value} ${l.lemma} senses ${senses.length}');
    for (final s in senses.take(3)) {
      final tr = (await sdk.knowledge.getTranslationsOfSense(s.id)).valueOrNull!;
      out.add('  ${s.id.value} tr ${tr.map((t) => t.targetText).join('|')}');
    }
    final ex = (await sdk.knowledge.getExamplesOfLexeme(l.id)).valueOrNull!;
    out.add('  examples ${ex.map((e) => e.id.value).join(',')}');
    for (final e in ex.take(2)) {
      final tr =
          (await sdk.knowledge.getTranslationsOfExample(e.id)).valueOrNull!;
      out.add('  ${e.id.value} -> ${tr.map((t) => t.id.value).join(',')}');
    }
  }
  return out;
}

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln('Usage: dart run tool/pack_spot_check.dart <full.sqlite> '
        '<pack.sqlite>...');
    exitCode = 64;
    return;
  }
  var sw = Stopwatch()..start();
  final full = (await LexiconSdkBuilder()
          .openFiles(knowledgeDatabase: File(args.first)))
      .valueOrNull!;
  stdout.writeln('open full: ${sw.elapsedMilliseconds} ms');
  sw = Stopwatch()..start();
  final packs = (await LexiconSdkBuilder()
          .openPacks(packs: [for (final p in args.skip(1)) File(p)]))
      .valueOrNull!;
  stdout.writeln('open packs ${packs.packs.map((p) => p.packId).join(',')}: '
      '${sw.elapsedMilliseconds} ms');
  var same = true;
  for (final (word, lang) in _words) {
    sw = Stopwatch()..start();
    final a = await _describe(full, word, lang);
    final ta = sw.elapsedMilliseconds;
    sw = Stopwatch()..start();
    final b = await _describe(packs, word, lang);
    final tb = sw.elapsedMilliseconds;
    final equal = a.join('\n') == b.join('\n');
    same &= equal;
    stdout.writeln('$word ($lang): ${equal ? 'same' : 'DIFFERENT'}, '
        'full $ta ms, packs $tb ms');
    if (!equal) {
      stdout.writeln('  full:\n    ${a.join('\n    ')}');
      stdout.writeln('  packs:\n    ${b.join('\n    ')}');
    }
  }
  await full.close();
  await packs.close();
  stdout.writeln(same ? 'ALL SAME' : 'DIFFERENCES FOUND');
  exitCode = same ? 0 : 1;
}
