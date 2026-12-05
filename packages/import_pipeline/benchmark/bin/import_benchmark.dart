// Import benchmark (Requirement 18.9): wall-clock time of a full pipeline run
// (Source -> ... -> Publish) producing a Dataset_Release.
//
//   dart run benchmark/bin/import_benchmark.dart [--smoke] [--out=file.md]
//
// --smoke: tiny dataset, one run, no timing assertions (CI).
// Default: 100,000 Lexemes (each with one WordSense and one Translation, so
// 300,000 records), 3 runs. There is no latency target for import; the report
// lists the timings only. The p95 of n runs is the nearest-rank value, which
// for n = 3 is the slowest run.
import 'dart:io';

import 'package:benchmark_harness/benchmark_harness.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';

const _syllables = [
  'ba', 'ko', 'mi', 'ta', 'ru', 'ne', 'so', 'li', //
  'pa', 'de', 'vu', 'ha', 'zi', 'go', 'fe', 'ju',
];

String _lemma(int i) {
  final parts = <String>[];
  var n = i;
  do {
    parts.add(_syllables[n % 16]);
    n ~/= 16;
  } while (n > 0);
  return parts.reversed.join();
}

class _GeneratedAdapter implements ImportAdapter {
  _GeneratedAdapter(this.size);
  final int size;

  @override
  String get sourceName => 'bench';

  @override
  Stream<RawRecord> read(SourceConfig config) async* {
    for (var i = 0; i < size; i++) {
      yield RawRecord(
          entityType: 'lexeme',
          sourceRecordKey: 'l$i',
          fields: {'lemma': _lemma(i), 'partOfSpeech': 'noun'});
      yield RawRecord(
          entityType: 'wordSense',
          sourceRecordKey: 's$i',
          fields: {
            'lexemeKey': 'l$i',
            'definitionText': 'meaning of ${_lemma(i)}',
            'senseOrder': 0
          });
      yield RawRecord(
          entityType: 'translation',
          sourceRecordKey: 't$i',
          fields: {
            'wordSenseKey': 's$i',
            'targetText': 'nghĩa $i',
            'targetLanguageCode': 'vi'
          });
    }
  }
}

final class _ImportBench extends AsyncBenchmarkBase {
  _ImportBench(this.size) : super('import (full pipeline run)');
  final int size;
  final List<int> millis = [];
  int records = 0;
  int dbBytes = 0;

  @override
  Future<void> run() async {
    final out = Directory.systemTemp.createTempSync('lkp_import_bench_');
    try {
      final sw = Stopwatch()..start();
      PublishResult? published;
      final r = await ImportPipeline(
        licenseManifest: const SourceLicenseManifest({
          'bench': SourceLicenseEntry(
              licenseId: 'CC-BY-SA-4.0', attributionText: 'bench'),
        }),
        stages: standardStages(
          publish: publishStage(
            PublishConfig(
                outputDirectory: out,
                version: '1.0.0',
                publishedAt: DateTime.utc(2024, 6, 1)),
            onPublished: (p) => published = p,
          ),
        ),
      ).run(adapters: [
        _GeneratedAdapter(size)
      ], configs: {
        'bench': SourceConfig(
            sourceName: 'bench',
            datasetVersion: 'v1',
            languageCode: LanguageCode('en'),
            importTimestamp: DateTime.utc(2024, 1, 2)),
      });
      sw.stop();
      records = r.records.length;
      dbBytes = published!.databaseFile.lengthSync();
      millis.add(sw.elapsedMilliseconds);
    } finally {
      out.deleteSync(recursive: true);
    }
  }
}

Future<void> main(List<String> args) async {
  final smoke = args.contains('--smoke');
  final size = smoke ? 300 : 100000;
  final runs = smoke ? 1 : 3;
  final bench = _ImportBench(size);
  await bench.setup();
  for (var i = 0; i < runs; i++) {
    stdout.writeln('Import run ${i + 1}/$runs ($size Lexemes)...');
    await bench.exercise();
  }
  if (smoke) {
    stdout.writeln('smoke ok: import (${bench.records} records)');
    return;
  }

  final sorted = List.of(bench.millis)..sort();
  final p95 = sorted[(0.95 * sorted.length).ceil() - 1];
  final cpu = Platform.environment['PROCESSOR_IDENTIFIER'] ?? 'unknown CPU';
  final report = StringBuffer()
    ..writeln('# Import benchmark')
    ..writeln()
    ..writeln('- Date (UTC): ${DateTime.now().toUtc().toIso8601String()}')
    ..writeln('- Device: ${Platform.localHostname}; ${Platform.operatingSystem} '
        '(${Platform.operatingSystemVersion}); $cpu; '
        '${Platform.numberOfProcessors} logical processors; '
        'Dart ${Platform.version.split(' ').first}')
    ..writeln('- Dataset size: $size Lexemes '
        '(${bench.records} pipeline records: 1 WordSense and 1 Translation '
        'per Lexeme)')
    ..writeln('- Output Knowledge_Database: '
        '${(bench.dbBytes / 1048576).toStringAsFixed(1)} MiB')
    ..writeln()
    ..writeln('| Benchmark | runs | run times (s) | p95 s | target |')
    ..writeln('|---|---|---|---|---|')
    ..writeln('| ${bench.name} | $runs | '
        '${bench.millis.map((m) => (m / 1000).toStringAsFixed(1)).join(', ')} | '
        '${(p95 / 1000).toStringAsFixed(1)} | none defined |')
    ..writeln()
    ..writeln('Includes Source, Import, Normalize, Validate, Enrich, Quality '
        'Review and Publish (database, FTS and trigram tables, manifest, '
        'checksum, VACUUM). Generated in-memory input, no file parsing.');
  stdout.writeln(report);
  final out = args.where((a) => a.startsWith('--out=')).firstOrNull;
  if (out != null) {
    File(out.substring(6))
      ..createSync(recursive: true)
      ..writeAsStringSync(report.toString());
  }
}
