import 'dart:convert';
import 'dart:io';

import 'package:lexicon_data/lexicon_data.dart' show PackTier;
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

const String splitUsage = '''
Usage: dart run import_pipeline:split_release --release <full.sqlite>
         --out <dir> --version <packVersion> [--tiers <tiers.tsv>]
         [--default-tier core|ext|none] [--sources <selection_sources.json>]
         [--frequencies <word_frequencies.tsv>]

  --release <file>    Full release Knowledge_Database. Required.
  --out <dir>         Output directory for packs and catalog.json. Required.
  --version <v>       Pack version, e.g. 2026.12.10. Required.
  --tiers <file>      Tier_Assignment: "<lexeme stable id>\\t<core|ext|none>"
                      per line. A language with a core lexeme is split into
                      <lang>-core and <lang>-ext; others get <lang>-full.
                      Lexemes in none are in no pack.
  --default-tier <t>  Tier of unlisted lexemes (default ext). Use none with
                      the tiers.tsv of select_vocabulary.
  --sources <file>    selection_sources.json of select_vocabulary; its
                      sources and licenses are listed in the catalog.
  --frequencies <f>   word_frequencies.tsv of select_vocabulary: packs of
                      its languages (Chinese) get a word_frequency table.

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
  final (validTier, defaultTier) = switch (opt('--default-tier')) {
    null || 'ext' => (true, PackTier.ext),
    'core' => (true, PackTier.core),
    'none' => (true, null),
    _ => (false, null),
  };
  if (release == null || outDir == null || version == null || !validTier) {
    e.writeln(splitUsage);
    return 64;
  }
  final sourcesPath = opt('--sources');
  final sources = <String, List<Object?>>{};
  if (sourcesPath != null) {
    try {
      final decoded = jsonDecode(File(sourcesPath).readAsStringSync());
      if (decoded is! Map) throw const FormatException('not an object');
      for (final entry in decoded.entries) {
        sources['${entry.key}'] = entry.value as List<Object?>;
      }
    } on Object catch (x) {
      e.writeln('Invalid --sources file: $x');
      return 65;
    }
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
        sources: sources,
        wordFrequencies: switch (opt('--frequencies')) {
          final String f => File(f),
          null => null,
        },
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
