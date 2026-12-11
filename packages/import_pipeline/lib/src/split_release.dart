import 'dart:io';

import 'package:lexicon_data/lexicon_data.dart' show PackTier;
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

const String splitUsage = '''
Usage: dart run import_pipeline:split_release --release <full.sqlite>
         --out <dir> --version <packVersion> [--tiers <tiers.tsv>]
         [--default-tier core|ext]

  --release <file>    Full release Knowledge_Database. Required.
  --out <dir>         Output directory for packs and catalog.json. Required.
  --version <v>       Pack version, e.g. 2026.12.10. Required.
  --tiers <file>      Tier_Assignment: "<lexeme stable id>\\t<core|ext>" per
                      line. A language with a core lexeme is split into
                      <lang>-core and <lang>-ext; others get <lang>-full.
  --default-tier <t>  Tier of unlisted lexemes in a split language
                      (default ext).

Exit codes: 0 ok, 64 usage, 65 invalid input or a Hard_Reference that does
not resolve (no catalog written), 66 file error.
''';

/// Runs the split CLI. Returns the process exit code.
Future<int> runSplitCli(List<String> args,
    {StringSink? out, StringSink? err}) async {
  final o = out ?? stdout;
  final e = err ?? stderr;
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  if (args.contains('--help') || args.contains('-h')) {
    o.writeln(splitUsage);
    return 0;
  }
  final release = opt('--release');
  final outDir = opt('--out');
  final version = opt('--version');
  final defaultTier = switch (opt('--default-tier')) {
    null || 'ext' => PackTier.ext,
    'core' => PackTier.core,
    _ => null,
  };
  if (release == null ||
      outDir == null ||
      version == null ||
      defaultTier == null) {
    e.writeln(splitUsage);
    return 64;
  }
  try {
    final sw = Stopwatch()..start();
    final result = await splitRelease(
      SplitConfig(
        release: File(release),
        outputDirectory: Directory(outDir),
        version: version,
        tierAssignment: switch (opt('--tiers')) {
          final String t => File(t),
          null => null,
        },
        defaultTier: defaultTier,
      ),
      log: e.writeln,
    );
    if (result.unknownTierIds > 0) {
      e.writeln('Warning: ${result.unknownTierIds} Tier_Assignment ids are '
          'not lexemes of the release');
    }
    if (!result.ok) {
      e.writeln('Hard_Reference check failed, no catalog written:');
      for (final v in result.violations.take(20)) {
        e.writeln('  $v');
      }
      return 65;
    }
    for (final p in result.packs) {
      o.writeln('${p.info.packId} ${p.file.path} sha256 '
          '${p.manifest['sha256']}');
    }
    o.writeln('Catalog ${result.catalogFile!.path} '
        '(${sw.elapsed.inSeconds} s)');
    return 0;
  } on FormatException catch (x) {
    e.writeln('Invalid input: ${x.message}');
    return 65;
  } on FileSystemException catch (x) {
    e.writeln('File error: ${x.message} ${x.path ?? ''}');
    return 66;
  } on sqlite.SqliteException catch (x) {
    e.writeln('Invalid input: ${x.message}');
    return 65;
  }
}
