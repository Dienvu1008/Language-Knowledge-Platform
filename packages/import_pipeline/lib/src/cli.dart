import 'dart:convert';
import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';

import 'license_gate.dart';
import 'model.dart';
import 'pipeline.dart';
import 'publish.dart';
import 'stages.dart';

/// Creates an adapter by name for the CLI. Register new adapters in
/// `bin/import.dart`; the pipeline itself does not change (Requirement 20.4).
typedef AdapterFactory = ImportAdapter Function();

const String importUsage = '''
Usage: dart run import_pipeline:import --config <build.json> --out <dir> [options]

  --config <file>    Build config (JSON), see below. Required.
  --out <dir>        Output directory for the release files. Required.
  --previous <file>  release_history.json of the previous release (optional).
  --id-remap <file>  JSON object of old -> new Stable_Identifier (optional).

Build config:
{
  "version": "2024.06.01",
  "publishedAt": "2024-06-01T00:00:00Z",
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
      final adapter = factory();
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
        options: (s['options'] as Map<String, Object?>?) ?? const {},
      );
    }

    final previousPath = opt('--previous');
    final remapPath = opt('--id-remap');
    final remap = remapPath == null
        ? <String, String>{}
        : (jsonDecode(File(remapPath).readAsStringSync()) as Map)
            .map((k, v) => MapEntry(k as String, v as String));

    PublishResult? published;
    final base = standardStages(
      previous: previousPath == null
          ? null
          : readPreviousRelease(File(previousPath)),
      publish: publishStage(
        PublishConfig(
          outputDirectory: Directory(outPath),
          version: config['version'] as String,
          publishedAt: DateTime.parse(config['publishedAt'] as String).toUtc(),
          idRemap: remap,
        ),
        onPublished: (r) => published = r,
      ),
    );

    final result = await ImportPipeline(
      licenseManifest: SourceLicenseManifest(licenses),
      stages: base,
    ).run(adapters: used, configs: configs);

    for (final r in result.rejections) {
      stderrSink.writeln('Rejected source: $r');
    }
    for (final v in result.validationReport) {
      stderrSink.writeln('Excluded ${v.recordId}: ${v.violatedConstraint}');
    }
    final p = published;
    if (p == null) {
      stderrSink.writeln('Publish did not run.');
      return 1;
    }
    stdoutSink.writeln('Published ${p.databaseFile.path}');
    stdoutSink.writeln('sha256 ${p.checksum}');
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
