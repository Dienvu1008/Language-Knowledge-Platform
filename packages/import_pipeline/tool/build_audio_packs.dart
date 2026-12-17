// Builds the audio packs of a release (pm-2-audio task 3.3).
//
// Usage: dart run tool/build_audio_packs.dart --release <full.sqlite>
//          --tiers <tiers.tsv> --out <packs dir> --version <v>
//          --cache <dir> [--languages en,vi,de,zh] [--ffmpeg <path>]
//          [--limit <n lexemes per language>]
// The release's release_metadata.sqlite must sit next to it. Commons
// answers, MP3 downloads and encodings are cached in --cache, so a second
// run only does what is missing. Writes <lang>-audio packs and
// audio_report.json into --out and adds the packs to its catalog.json.
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';

Future<void> main(List<String> args) async {
  String? opt(String n) {
    final i = args.indexOf(n);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final release = opt('--release');
  final tiers = opt('--tiers');
  final out = opt('--out');
  final version = opt('--version');
  final cache = opt('--cache');
  if (release == null || tiers == null || out == null || version == null ||
      cache == null) {
    stderr.writeln('Usage: dart run tool/build_audio_packs.dart --release '
        '<full.sqlite> --tiers <tiers.tsv> --out <dir> --version <v> '
        '--cache <dir> [--languages en,vi,de,zh] [--ffmpeg <path>] '
        '[--limit <n>]');
    exitCode = 64;
    return;
  }
  final ffmpeg = opt('--ffmpeg') ?? 'ffmpeg';
  try {
    final v = await Process.run(ffmpeg, ['-hide_banner', '-version']);
    stdout.writeln('${v.stdout}'.split('\n').first.trim());
  } on ProcessException {
    stderr.writeln('ffmpeg not found ($ffmpeg); install it or pass --ffmpeg');
    exitCode = 66;
    return;
  }
  final releaseFile = File(release);
  final cacheDir = Directory(cache)..createSync(recursive: true);
  final client = HttpClient()..userAgent = commonsUserAgent;
  final sw = Stopwatch()..start();
  try {
    final reports = await buildAudioPacks(
      release: releaseFile,
      metadata: File('${releaseFile.parent.path}/$releaseMetadataFileName'),
      tiers: File(tiers),
      out: Directory(out),
      version: version,
      languages: (opt('--languages') ?? 'en,vi,de,zh').split(','),
      commons: CommonsMetadata(
          fetch: commonsFetcher(client),
          cacheFile: File('${cacheDir.path}/commons.jsonl')),
      downloads: Mp3Downloads(directory: cacheDir, fetch: bytesFetcher(client)),
      encoded: EncodedCache(directory: cacheDir, encoder: ffmpegEncoder(ffmpeg)),
      limit: int.tryParse(opt('--limit') ?? ''),
      log: (m) => stdout.writeln('[audio] $m'),
    );
    for (final r in reports) {
      stdout.writeln('${r.language}: ${r.clips} clips, ${r.lexemesWithClips} of '
          '${r.coreLexemes} core lexemes, '
          '${(r.bytes / 1048576).toStringAsFixed(1)} MB; missing '
          '${r.missingOnCommons}, too long ${r.tooLong}, not downloadable '
          '${r.notDownloadable}, encode failures ${r.encodeFailures}, '
          'skipped licenses ${r.skippedLicenses}; '
          'pack ${r.pack?.manifest['size'] ?? '-'} bytes');
    }
    stdout.writeln('done in ${sw.elapsed}');
  } finally {
    client.close();
  }
}
