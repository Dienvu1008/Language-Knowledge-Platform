// Spot-checks SDK reads on a full release against its Pack_Set
// (language-packs task 9.1): search headword matches, entries, senses,
// translations and examples for a few words, with timings.
//
// Usage: dart run tool/pack_spot_check.dart [--selection tiers.tsv]
//          <full.sqlite> <pack.sqlite>...
// With --selection (the tiers.tsv the packs were split by), Words outside
// the selection are left out on the full side, so a correct split prints
// ALL SAME and exits 0.
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

const _words = [
  ('house', 'en'), ('run', 'en'), ('look up', 'en'), ('set', 'en'),
  ('nhà', 'vi'), ('xe đạp', 'vi'), ('người', 'vi'), ('chạy', 'vi'),
  ('Haus', 'de'), ('anrufen', 'de'), ('Straßenbahn', 'de'),
  ('学习', 'zh'), ('中国', 'zh'), ('行', 'zh'),
];

/// Search results read per word.
const _limit = 20;

/// Describes [word] as [sdk] reads it. With [selected] (the full release
/// side of a selection, `--selection tiers.tsv`), lexemes outside the
/// selection are left out, since they are in no pack.
Future<List<String>> _describe(LexiconSdk sdk, String word, String lang,
    {Set<String>? selected}) async {
  bool keep(String id) => selected == null || selected.contains(id);
  final out = <String>[];
  // Unselected lexemes can push selected ones past the limit on the full
  // side, so it reads more and keeps the first [_limit] selected.
  final hits = [
    for (final h in (await sdk.search(word,
            sourceLanguage: LanguageCode(lang),
            limit: selected == null ? _limit : _limit * 20))
        .valueOrNull!)
      if (keep(h.lexemeId.value)) h,
  ].take(_limit);
  // Exact headword hits only: which prefix hits fill the first [_limit]
  // depends on the other Words in the file, so a release and its packs
  // legitimately differ there.
  out.add('exact hits ${[
    for (final h in hits)
      if (h.matchedField == MatchedField.headword &&
          h.matchKind.index <= MatchKind.exactFolded.index)
        '${h.matchKind.name}:${h.stableId.value}',
  ].join(',')}');
  final lexemes = [
    for (final l in (await sdk.knowledge
            .findLexemesByLemma(word, languageCode: LanguageCode(lang)))
        .valueOrNull!)
      if (keep(l.id.value)) l,
  ];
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

Future<void> main(List<String> arguments) async {
  final args = [...arguments];
  Set<String>? selected;
  final s = args.indexOf('--selection');
  if (s >= 0 && s + 1 < args.length) {
    selected = {
      for (final line in File(args[s + 1]).readAsLinesSync())
        if (line.split('\t') case [final id, final tier] when tier != 'none')
          id,
    };
    args.removeRange(s, s + 2);
  }
  if (args.length < 2) {
    stderr.writeln('Usage: dart run tool/pack_spot_check.dart '
        '[--selection tiers.tsv] <full.sqlite> <pack.sqlite>...');
    exitCode = 64;
    return;
  }
  var sw = Stopwatch()..start();
  final full = (await LexiconSdkBuilder()
          .openFiles(knowledgeDatabase: File(args.first)))
      .valueOrNull!;
  stdout.writeln('open full: ${sw.elapsedMilliseconds} ms'
      '${selected == null ? '' : ' (selection: ${selected.length} lexemes)'}');
  sw = Stopwatch()..start();
  final packs = (await LexiconSdkBuilder()
          .openPacks(packs: [for (final p in args.skip(1)) File(p)]))
      .valueOrNull!;
  stdout.writeln('open packs ${packs.packs.map((p) => p.packId).join(',')}: '
      '${sw.elapsedMilliseconds} ms');
  var same = true;
  for (final (word, lang) in _words) {
    sw = Stopwatch()..start();
    final a = await _describe(full, word, lang, selected: selected);
    final ta = sw.elapsedMilliseconds;
    sw = Stopwatch()..start();
    final b = await _describe(packs, word, lang);
    final tb = sw.elapsedMilliseconds;
    final equal = a.join('\n') == b.join('\n');
    same &= equal;
    stdout.writeln('$word ($lang): ${equal ? 'same' : 'DIFFERENT'}, '
        'full $ta ms, packs $tb ms');
    if (!equal) {
      String cut(String s) => s.length <= 300 ? s : '${s.substring(0, 300)}…';
      for (var i = 0; i < a.length || i < b.length; i++) {
        final x = i < a.length ? a[i] : '(none)';
        final y = i < b.length ? b[i] : '(none)';
        if (x == y) continue;
        stdout.writeln('  line $i\n    full:  ${cut(x)}\n    packs: ${cut(y)}');
      }
    }
  }
  await full.close();
  await packs.close();
  stdout.writeln(same ? 'ALL SAME' : 'DIFFERENCES FOUND');
  exitCode = same ? 0 : 1;
}
