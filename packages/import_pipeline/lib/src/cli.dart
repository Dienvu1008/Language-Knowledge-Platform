import 'dart:convert';
import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';

import 'license_gate.dart';
import 'model.dart';
import 'publish.dart';
import 'selection/cbpack.dart';
import 'stages.dart';
import 'streaming.dart';

/// Creates an adapter by name for the CLI. Register new adapters in
/// `bin/import.dart`; the pipeline itself does not change (Requirement 20.4).
/// [options] is the `options` object of the source in the build config.
typedef AdapterFactory = ImportAdapter Function(Map<String, Object?> options);

const String importUsage = '''
Usage: dart run import_pipeline:import --config <build.json> --out <dir> [options]

  --config <file>    Build config (JSON), see below. Required.
  --out <dir>        Output directory for the release files. Required.
  --previous <file>  release_history.sqlite (or .json) of the previous
                     release (optional).
  --id-remap <file>  JSON object of old -> new Stable_Identifier (optional).
  --batch-size <n>   Records per processing batch (default 20000). Memory use
                     grows with the batch size, not with the source size.
  --staging-dir <d>  Directory for the temporary staging database (default:
                     system temp). Use a fast local disk for large sources.

Build config:
{
  "version": "2024.06.01",
  "publishedAt": "2024-06-01T00:00:00Z",
  "mergeLexemes": false,
  "sources": [{
    "adapter": "<registered adapter name>",
    "datasetVersion": "20240601",
    "languageCode": "en",
    "importTimestamp": "2024-06-01T00:00:00Z",
    "inputPath": "data/dump.jsonl",
    "options": {},
    "license": {"licenseId": "CC-BY-SA-4.0", "attributionText": "..."}
  }]
}
Timestamps are read from the config, never from the clock.
Several sources may use the same adapter; give each a distinct
"options": {"sourceName": "..."} so their Stable_Identifiers do not collide.
Every exclusion is written to <out>/validation_report.jsonl.
"mergeLexemes": true merges lexemes with the same language, lemma and part
of speech into one entry holding the senses of every source.
"sentenceCap": n (default 5) is the most corpus sentences (e.g. Tatoeba)
linked to one lexeme per source.
''';

/// Runs the import CLI. Returns the process exit code.
Future<int> runImportCli(
  List<String> args, {
  required Map<String, AdapterFactory> adapters,
  StringSink? out,
  StringSink? err,
}) async {
  final stdoutSink = out ?? stdout;
  final stderrSink = err ?? stderr;

  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  if (args.contains('--help') || args.contains('-h')) {
    stdoutSink.writeln(importUsage);
    return 0;
  }
  final configPath = opt('--config');
  final outPath = opt('--out');
  if (configPath == null || outPath == null) {
    stderrSink.writeln(importUsage);
    return 64;
  }

  try {
    final config =
        jsonDecode(File(configPath).readAsStringSync()) as Map<String, Object?>;
    final sources = (config['sources'] as List).cast<Map<String, Object?>>();

    final used = <ImportAdapter>[];
    final configs = <String, SourceConfig>{};
    final licenses = <String, SourceLicenseEntry>{};
    for (final s in sources) {
      final name = s['adapter'] as String;
      final factory = adapters[name];
      if (factory == null) {
        stderrSink.writeln(
            'Unknown adapter "$name". Known: ${(adapters.keys.toList()..sort()).join(', ')}');
        return 64;
      }
      final options = (s['options'] as Map<String, Object?>?) ?? const {};
      final adapter = factory(options);
      if (configs.containsKey(adapter.sourceName)) {
        stderrSink.writeln('Duplicate source name "${adapter.sourceName}". '
            'Set a distinct options.sourceName for each source.');
        return 64;
      }
      final lic = s['license'] as Map<String, Object?>?;
      used.add(adapter);
      licenses[adapter.sourceName] = SourceLicenseEntry(
        licenseId: lic?['licenseId'] as String?,
        attributionText: lic?['attributionText'] as String?,
      );
      configs[adapter.sourceName] = SourceConfig(
        sourceName: adapter.sourceName,
        datasetVersion: s['datasetVersion'] as String,
        languageCode: LanguageCode(s['languageCode'] as String),
        importTimestamp: DateTime.parse(s['importTimestamp'] as String).toUtc(),
        inputPath: s['inputPath'] as String?,
        options: options,
      );
    }

    final previousPath = opt('--previous');
    final remapPath = opt('--id-remap');
    final remap = remapPath == null
        ? <String, String>{}
        : (jsonDecode(File(remapPath).readAsStringSync()) as Map)
            .map((k, v) => MapEntry(k as String, v as String));

    final batchArg = opt('--batch-size');
    final batchSize = batchArg == null ? 20000 : int.tryParse(batchArg);
    if (batchSize == null || batchSize <= 0) {
      stderrSink.writeln('--batch-size must be a positive integer');
      return 64;
    }

    PreviousReleaseLookup? previous;
    SqlitePreviousRelease? previousDb;
    if (previousPath != null) {
      final file = File(previousPath);
      if (!file.existsSync()) {
        throw FileSystemException(
            'Previous release history not found', previousPath);
      }
      previous = previousPath.toLowerCase().endsWith('.json')
          ? readPreviousRelease(file)
          : previousDb = SqlitePreviousRelease(file);
    }

    final StreamingRunResult result;
    try {
      result = await StreamingImportPipeline(
        licenseManifest: SourceLicenseManifest(licenses),
        publishConfig: PublishConfig(
          outputDirectory: Directory(outPath),
          version: config['version'] as String,
          publishedAt: DateTime.parse(config['publishedAt'] as String).toUtc(),
          idRemap: remap,
          sentenceCap: config['sentenceCap'] as int? ?? 5,
          segmentation: {
            for (final MapEntry(:key, :value)
                in ((config['segmentation'] as Map?) ?? const {}).entries)
              key as String: readCbpack(File(value as String)),
          },
        ),
        previous: previous,
        batchSize: batchSize,
        mergeLexemes: config['mergeLexemes'] as bool? ?? false,
        stagingDirectory: switch (opt('--staging-dir')) {
          final String d => Directory(d),
          null => null,
        },
        sampleSize: 20,
        onProgress: (p) => stderrSink.writeln('[${p.sourceName}] read '
            '${p.recordsRead} records, published ${p.recordsPublished}, '
            'excluded ${p.excluded}'),
        onPublishStep: (step, elapsed) => stderrSink.writeln(
            '[publish] $step: ${(elapsed.inMilliseconds / 1000).toStringAsFixed(1)} s'),
      ).run(adapters: used, configs: configs);
    } finally {
      previousDb?.close();
    }

    for (final r in result.rejections) {
      stderrSink.writeln('Rejected source: $r');
    }
    for (final v in result.validationSample) {
      stderrSink.writeln('Excluded ${v.recordId}: ${v.violatedConstraint}');
    }
    if (result.excludedCount > result.validationSample.length) {
      stderrSink.writeln('... ${result.excludedCount} exclusions in total, '
          'see ${result.validationReportFile.path}');
    }
    final p = result.published;
    stdoutSink.writeln('Published ${p.databaseFile.path}');
    stdoutSink.writeln('sha256 ${p.checksum}');
    stdoutSink.writeln('counts ${jsonEncode(p.manifest['counts'])}');
    return 0;
  } on FormatException catch (e) {
    stderrSink.writeln('Invalid input: ${e.message}');
    return 65;
  } on ArgumentError catch (e) {
    stderrSink.writeln('Invalid input: $e');
    return 65;
  } on FileSystemException catch (e) {
    stderrSink.writeln('File error: ${e.message} ${e.path ?? ''}');
    return 66;
  }
}
