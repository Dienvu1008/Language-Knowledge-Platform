// Media spot check over a Pack_Set with media packs (media task 5):
// pictures, credits and read latency for a few words, and the first picture
// of each saved as SVG for viewing.
//
// Usage: dart run tool/media_spot_check.dart [--save <dir>] <pack.sqlite>...
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

const _words = [
  ('dog', 'en'), ('house', 'en'), ('apple', 'en'), ('Germany', 'en'),
  ('chó', 'vi'), ('máy ảnh', 'vi'), ('Việt Nam', 'vi'),
  ('Hund', 'de'), ('Ballon', 'de'), ('Deutschland', 'de'),
  ('狗', 'zh'), ('菠萝', 'zh'), ('手机', 'zh'),
];

Future<void> main(List<String> arguments) async {
  final args = [...arguments];
  String? save;
  final s = args.indexOf('--save');
  if (s >= 0 && s + 1 < args.length) {
    save = args[s + 1];
    args.removeRange(s, s + 2);
  }
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/media_spot_check.dart '
        '[--save <dir>] <pack.sqlite>...');
    exitCode = 64;
    return;
  }
  final sdk = (await LexiconSdkBuilder()
          .openPacks(packs: [for (final p in args) File(p)]))
      .valueOrNull!;
  stdout.writeln('packs: ${sdk.packs.map((p) => p.packId).join(',')}');
  final times = <int>[];
  for (final (word, lang) in _words) {
    final lexemes = (await sdk.knowledge
            .findLexemesByLemma(word, languageCode: LanguageCode(lang)))
        .valueOrNull!;
    var shown = false;
    for (final l in lexemes) {
      final sw = Stopwatch()..start();
      final pictures =
          (await sdk.knowledge.getIllustrations(l.id)).valueOrNull!;
      times.add(sw.elapsedMicroseconds);
      if (pictures.isEmpty) continue;
      shown = true;
      stdout.writeln('$word ($lang) ${l.partOfSpeech}: '
          '${pictures.length} pictures');
      for (final p in pictures) {
        stdout.writeln('    ${p.mediaAssetId} ${p.mediaType} '
            '${p.bytes.length} B ${p.licenseId}: ${p.credit}');
      }
      if (save != null) {
        final dir = Directory(save)..createSync(recursive: true);
        final name = pictures.first.mediaAssetId.replaceAll(':', '_');
        File('${dir.path}/${lang}_${word}_${l.partOfSpeech}_$name.svg')
            .writeAsBytesSync(pictures.first.bytes);
      }
    }
    if (!shown) stdout.writeln('$word ($lang): no picture');
  }
  times.sort();
  String ms(int us) => (us / 1000).toStringAsFixed(1);
  if (times.isNotEmpty) {
    stdout.writeln('getIllustrations n=${times.length} p50 '
        '${ms(times[times.length ~/ 2])} ms p95 '
        '${ms(times[(times.length * 95) ~/ 100])} ms max ${ms(times.last)} ms');
  }
  await sdk.close();
}
