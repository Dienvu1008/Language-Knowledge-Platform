// Shared helpers for the benchmark entry points under benchmark/bin.
import 'dart:io';

import 'package:benchmark_harness/benchmark_harness.dart';

/// Dataset size used for the full run (Requirements 5.12, 6.12).
const int fullDatasetSize = 100000;

/// Dataset size used by `--smoke` (CI): tiny, no timing assertions.
const int smokeDatasetSize = 300;

/// Latency target in milliseconds at the 95th percentile.
const int searchTargetMs = 100;
const int lookupTargetMs = 50;

/// One latency benchmark: each [run] times one operation from [ops],
/// cycling through them, and records the elapsed microseconds.
final class LatencyBench extends AsyncBenchmarkBase {
  LatencyBench(super.name, this.ops) : assert(ops.isNotEmpty);

  final List<Future<void> Function()> ops;
  final List<int> samplesMicros = [];
  int _next = 0;

  @override
  Future<void> run() async {
    final op = ops[_next++ % ops.length];
    final sw = Stopwatch()..start();
    await op();
    sw.stop();
    samplesMicros.add(sw.elapsedMicroseconds);
  }

  /// Smoke: run every op once through the harness, no timing expectations.
  Future<void> smoke() async {
    await setup();
    for (var i = 0; i < ops.length; i++) {
      await exercise();
    }
    await teardown();
  }

  /// Full: harness warm-up, then measure for [millis] and keep the samples.
  Future<LatencySummary> full({int millis = 8000}) async {
    await setup();
    await AsyncBenchmarkBase.measureFor(warmup, 500);
    samplesMicros.clear();
    await AsyncBenchmarkBase.measureFor(exercise, millis);
    await teardown();
    return LatencySummary(name, List.of(samplesMicros));
  }
}

final class LatencySummary {
  LatencySummary(this.name, List<int> samples)
      : samples = (List.of(samples)..sort());

  final String name;
  final List<int> samples; // sorted, microseconds

  int get n => samples.length;

  /// Nearest-rank percentile in milliseconds.
  double percentileMs(double p) {
    final rank = (p / 100 * n).ceil().clamp(1, n);
    return samples[rank - 1] / 1000;
  }

  double get meanMs => samples.reduce((a, b) => a + b) / n / 1000;
}

/// `--out=<path>` value, if given.
String? outPath(List<String> args) {
  for (final a in args) {
    if (a.startsWith('--out=')) return a.substring(6);
  }
  return null;
}

/// Device identifier recorded with every result (Requirement 18.9).
String deviceIdentifier() {
  final cpu = Platform.environment['PROCESSOR_IDENTIFIER'] ?? 'unknown CPU';
  return '${Platform.localHostname}; ${Platform.operatingSystem} '
      '(${Platform.operatingSystemVersion}); $cpu; '
      '${Platform.numberOfProcessors} logical processors; '
      'Dart ${Platform.version.split(' ').first}';
}

String _f(double v) => v.toStringAsFixed(3);

/// Markdown report for [summaries]; `target` is the p95 budget in ms or null.
String renderReport({
  required String title,
  required int datasetSize,
  required List<(LatencySummary, int?)> rows,
  String notes = '',
}) {
  final b = StringBuffer()
    ..writeln('# $title')
    ..writeln()
    ..writeln('- Date (UTC): ${DateTime.now().toUtc().toIso8601String()}')
    ..writeln('- Device: ${deviceIdentifier()}')
    ..writeln('- Dataset size: $datasetSize Lexemes')
    ..writeln()
    ..writeln('| Benchmark | n | mean ms | p50 ms | p95 ms | p99 ms | max ms | '
        'target p95 | result |')
    ..writeln('|---|---|---|---|---|---|---|---|---|');
  for (final (s, target) in rows) {
    final p95 = s.percentileMs(95);
    final res = target == null ? 'n/a' : (p95 <= target ? 'met' : 'MISSED');
    b.writeln('| ${s.name} | ${s.n} | ${_f(s.meanMs)} | '
        '${_f(s.percentileMs(50))} | ${_f(p95)} | ${_f(s.percentileMs(99))} | '
        '${_f(s.samples.last / 1000)} | '
        '${target == null ? '-' : '$target ms'} | $res |');
  }
  if (notes.isNotEmpty) b..writeln()..writeln(notes);
  return b.toString();
}
