// Builds the media packs of a release (media task 3.2, design M9).
//
// Usage: dart run tool/build_media_packs.dart --packs <packs dir>
//          --version <v> --cldr <dir> --cldr-version <v>
//          --emoji-test <emoji-test.txt> --noto <dir> --noto-version <tag>
//          [--out <dir>] [--languages en,vi,de,zh]
// Reads the core packs knowledge_<lang>-core_<v>.sqlite in --packs and the
// local CLDR, emoji-test and Noto files; no network access. Writes
// <lang>-media packs and media_report.json into --out (default --packs)
// and adds the packs to its catalog.json.
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';

Future<void> main(List<String> args) async {
  String? opt(String n) {
    final i = args.indexOf(n);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final packs = opt('--packs');
  final version = opt('--version');
  final cldr = opt('--cldr');
  final cldrVersion = opt('--cldr-version');
  final emojiTest = opt('--emoji-test');
  final noto = opt('--noto');
  final notoVersion = opt('--noto-version');
  if ([packs, version, cldr, cldrVersion, emojiTest, noto, notoVersion]
      .contains(null)) {
    stderr.writeln('Usage: dart run tool/build_media_packs.dart --packs <dir> '
        '--version <v> --cldr <dir> --cldr-version <v> --emoji-test <file> '
        '--noto <dir> --noto-version <tag> [--out <dir>] '
        '[--languages en,vi,de,zh]');
    exitCode = 64;
    return;
  }
  final sw = Stopwatch()..start();
  final reports = await buildMediaPacks(
    packs: Directory(packs!),
    version: version!,
    out: Directory(opt('--out') ?? packs),
    languages: (opt('--languages') ?? 'en,vi,de,zh').split(','),
    inputs: (
      cldr: Directory(cldr!),
      cldrVersion: cldrVersion!,
      emojiTest: File(emojiTest!),
      noto: Directory(noto!),
      notoVersion: notoVersion!,
    ),
    log: (m) => stdout.writeln('[media] $m'),
  );
  for (final r in reports) {
    stdout.writeln('${r.language}: ${r.lexemesWithPictures} of '
        '${r.coreLexemes} core lexemes, ${r.illustrations} pictures, '
        '${r.artworks} artworks, ${(r.bytes / 1048576).toStringAsFixed(2)} MB; '
        'by rule ${r.byRule}; skipped ${r.skipped}; no artwork '
        '${r.noArtwork}, broken SVG ${r.brokenSvg}; pack '
        '${r.pack?.manifest['size'] ?? '-'} bytes');
  }
  stdout.writeln('done in ${sw.elapsed}');
}
