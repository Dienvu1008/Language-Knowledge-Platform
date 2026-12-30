// Downloads a published Dataset_Release from GitHub and checks it.
//
//   dart run example/download_release.dart [--tag <tag>] [--out <dir>] [--force]
//       [--languages en,vi] [--packs en-core,en-audio]
//
// Default: the single-file release data-2026.12.08 into example/data/ (the
// database the examples open; 1.25 GB download, 3.7 GB on disk).
//
// --tag data-2026.12.18: the packs release. Without --languages or --packs
// all 16 packs (2.94 GB); `--languages en` gives en-core, en-ext, en-audio
// and en-media; dependencies are added (en-ext needs en-core). Each pack is
// checked against catalog.json. Open them with LexiconSdkBuilder.openPacks.
//
// --tag data-2026.12.18-full: the full release in parts (5.5 GB download,
// 11.4 GB on disk); the parts are checked against SHA256SUMS.txt, then the
// database against release_manifest.json. Pass it to the examples with --db.
//
// Run the same command again to resume an interrupted download. Put the
// files on an SSD: on a spinning disk the first queries take seconds.
import 'dart:io';

import 'src/release_download.dart';

const _repo = 'Dienvu1008/Language-Knowledge-Platform';

Future<void> main(List<String> args) async {
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  Set<String> list(String name) => {
        for (final s in (opt(name) ?? '').split(','))
          if (s.trim().isNotEmpty) s.trim(),
      };

  final tag = opt('--tag') ?? 'data-2026.12.08';
  final out = Directory(
      opt('--out') ?? Directory.fromUri(Platform.script.resolve('data/')).path);
  final client = HttpClient()..userAgent = 'lexicon_sdk-example';
  try {
    final report = await downloadRelease(
      client: client,
      base: Uri.parse('https://github.com/$_repo/releases/download/$tag/'),
      out: out,
      packs: list('--packs'),
      languages: list('--languages'),
      force: args.contains('--force'),
    );
    for (final f in report.files) {
      stdout.writeln('Saved ${f.path} (${f.lengthSync() ~/ (1024 * 1024)} MB)');
    }
    stdout.writeln('License: see LICENSE-DATA.txt in ${out.path}');
  } on ReleaseDownloadException catch (e) {
    stderr.writeln('Download failed: $e');
    exitCode = 1;
  } on IOException catch (e) {
    stderr.writeln('Download failed: $e');
    stderr.writeln('Run the same command again to resume.');
    exitCode = 1;
  } finally {
    client.close();
  }
}
