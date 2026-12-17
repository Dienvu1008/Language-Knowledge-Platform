// Audio spot check over a Pack_Set with audio packs (pm-2-audio task 5):
// recordings, credits and read latency for a few words, and the first clip
// of each saved as MP3 for listening.
//
// Usage: dart run tool/audio_spot_check.dart --save <dir> <pack.sqlite>...
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

const _words = [
  ('house', 'en'), ('water', 'en'), ('beautiful', 'en'),
  ('nhà', 'vi'), ('nước', 'vi'),
  ('Haus', 'de'), ('Straßenbahn', 'de'), ('anrufen', 'de'),
  ('学习', 'zh'), ('中国', 'zh'), ('你好', 'zh'),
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
    stderr.writeln('Usage: dart run tool/audio_spot_check.dart '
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
      final clips = (await sdk.knowledge.getAudioClips(l.id)).valueOrNull!;
      times.add(sw.elapsedMicroseconds);
      if (clips.isEmpty) continue;
      shown = true;
      stdout.writeln('$word ($lang) ${l.partOfSpeech}: ${clips.length} clips');
      for (final c in clips) {
        stdout.writeln('    ${c.region ?? '-'} ${c.bytes.length} B '
            '${c.durationMs ?? '-'} ms ${c.licenseId}: ${c.credit}');
      }
      if (save != null) {
        final dir = Directory(save)..createSync(recursive: true);
        File('${dir.path}/${lang}_${word}_${clips.first.region ?? 'x'}.mp3')
            .writeAsBytesSync(clips.first.bytes);
      }
    }
    if (!shown) stdout.writeln('$word ($lang): no recording');
  }
  times.sort();
  String ms(int us) => (us / 1000).toStringAsFixed(1);
  if (times.isNotEmpty) {
    stdout.writeln('getAudioClips n=${times.length} p50 '
        '${ms(times[times.length ~/ 2])} ms p95 '
        '${ms(times[(times.length * 95) ~/ 100])} ms max ${ms(times.last)} ms');
  }
  await sdk.close();
}
