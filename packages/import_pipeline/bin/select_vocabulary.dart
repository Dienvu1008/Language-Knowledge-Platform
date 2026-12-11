import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';

const _usage = '''
Usage: dart run import_pipeline:select_vocabulary --release <full.sqlite>
         --config <selection.json> --out <dir> [--metadata <release_metadata.sqlite>]

Scores every Word of each configured language and writes tiers.tsv (the
Tier_Assignment for split_release --default-tier none), selection_<lang>.json,
selection_sources.json and selection_report.md. See
.kiro/specs/vocabulary-selection/design.md for the config.

Exit codes: 0 ok, 64 usage, 65 invalid input (config, license, data), 66 file
error.
''';

Future<void> main(List<String> args) async {
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final release = opt('--release');
  final config = opt('--config');
  final out = opt('--out');
  if (args.contains('--help') || release == null || config == null ||
      out == null) {
    stderr.writeln(_usage);
    exitCode = args.contains('--help') ? 0 : 64;
    return;
  }
  final metadata = opt('--metadata') ??
      '${File(release).parent.path}${Platform.pathSeparator}'
          '$releaseMetadataFileName';
  try {
    final sw = Stopwatch()..start();
    runSelection(
      release: File(release),
      metadata: File(metadata),
      configPath: File(config),
      out: Directory(out),
      log: stderr.writeln,
    );
    stdout.writeln('Selection written to $out (${sw.elapsed.inSeconds} s)');
  } on FormatException catch (e) {
    stderr.writeln('Invalid input: ${e.message}');
    exitCode = 65;
  } on ArgumentError catch (e) {
    stderr.writeln('Invalid input: $e');
    exitCode = 65;
  } on FileSystemException catch (e) {
    stderr.writeln('File error: ${e.message} ${e.path ?? ''}');
    exitCode = 66;
  }
}
