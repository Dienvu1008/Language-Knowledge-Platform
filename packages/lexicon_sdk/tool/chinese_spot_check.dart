// Chinese spot check over a Pack_Set (chinese-language task 6):
// segmentation, lookup by Simplified and Traditional spelling with
// character parts, homographs, search by Traditional spelling, translations
// by language, and segmentation and lookup latency.
//
// Usage: dart run tool/chinese_spot_check.dart <pack.sqlite>...
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

final _zh = LanguageCode('zh');
final _display = [LanguageCode('vi'), LanguageCode('en')];

/// (sentence, tapped word).
const _lookups = [
  ('中国很大。', '中国'),
  ('中國很大。', '中國'),
  ('我在学习中文。', '学习'),
  ('我在學習中文。', '學習'),
  ('他们研究生命起源。', '生命'),
  ('他是研究生。', '研究生'),
  ('银行在那边。', '银行'),
  ('我们走吧，行不行？', '行'),
];

const _texts = [
  '研究生命起源',
  '我们在北京大学学习',
  '他是研究生',
  '我們在北京大學學習',
  '今天天气很好，我们去公园散步吧。',
];

Future<LookupResult?> _look(LexiconSdk sdk, String text, String word) async {
  final tokens = (await sdk.tokenize(text, _zh)).valueOrNull!;
  final token = tokens.where((t) => t.text == word).firstOrNull;
  if (token == null) return null;
  return (await sdk.lookupToken(
          token,
          text,
          _zh,
          LookupContext(
              token: token,
              surroundingText: text,
              sourceLanguage: _zh,
              kind: LookupContextKind.example)))
      .valueOrNull!;
}

Future<void> _describe(LexiconSdk sdk, Lexeme l) async {
  final forms = (await sdk.knowledge.getForms(l.id)).valueOrNull ?? const [];
  String of(LexemeFormKind k) => {
        for (final f in forms)
          if (f.kind == k) f.formText,
      }.join(', ');
  stdout.writeln('      pinyin ${of(LexemeFormKind.romanization)}'
      '  traditional ${of(LexemeFormKind.traditional)}');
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
    stderr.writeln(
        'Usage: dart run tool/chinese_spot_check.dart <pack.sqlite>...');
    exitCode = 64;
    return;
  }
  var sw = Stopwatch()..start();
  final sdk = (await LexiconSdkBuilder()
          .openPacks(packs: [for (final p in args) File(p)]))
      .valueOrNull!;
  stdout.writeln('open packs ${sdk.packs.map((p) => p.packId).join(',')}: '
      '${sw.elapsedMilliseconds} ms');

  for (final t in _texts) {
    final tokens = (await sdk.tokenize(t, _zh)).valueOrNull!;
    stdout.writeln('segment "$t": ${tokens.map((x) => x.text).join(' | ')}');
  }

  for (final (text, word) in _lookups) {
    final r = await _look(sdk, text, word);
    if (r == null) {
      stdout.writeln('"$text" [$word]: not a token');
      continue;
    }
    stdout.writeln('"$text" [$word]: ${r.candidates.length} candidates'
        '${r.isAmbiguous ? ' (ambiguous)' : ''}');
    for (final c in r.candidates.take(5)) {
      stdout.writeln('    ${c.matchKind.name} ${c.lexeme.lemma} '
          '(${c.lexeme.partOfSpeech}) senses ${c.senses.length}: '
          '${c.senses.isEmpty ? '' : c.senses.first.definitionText}');
      if (c.matchKind != LookupMatchKind.characterPart) {
        await _describe(sdk, c.lexeme);
      }
    }
  }

  for (final q in ['學習', '学习', '中國']) {
    final r = (await sdk.search(q, limit: 5)).valueOrNull ?? const [];
    stdout.writeln('search "$q": ${[
      for (final x in r) '${x.headword} ${x.matchKind.name}',
    ].join(', ')}');
  }

  String ms(int us) => (us / 1000).toStringAsFixed(1);
  String stats(List<int> times) {
    times.sort();
    return 'n=${times.length} p50 ${ms(times[times.length ~/ 2])} ms '
        'p95 ${ms(times[(times.length * 95) ~/ 100])} ms '
        'max ${ms(times.last)} ms';
  }

  final segment = <int>[];
  for (var i = 0; i < 50; i++) {
    for (final t in _texts) {
      sw = Stopwatch()..start();
      await sdk.tokenize(t, _zh);
      segment.add(sw.elapsedMicroseconds);
    }
  }
  stdout.writeln('tokenize ${stats(segment)}');

  final lookup = <int>[];
  for (var i = 0; i < 20; i++) {
    for (final (text, word) in _lookups) {
      sw = Stopwatch()..start();
      await _look(sdk, text, word);
      lookup.add(sw.elapsedMicroseconds);
    }
  }
  stdout.writeln('lookup ${stats(lookup)}');
  await sdk.close();
}
