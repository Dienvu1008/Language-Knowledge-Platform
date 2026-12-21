import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

/// Inputs for one language of the device benchmark: autocomplete prefixes
/// (their completions are also searched) and sentences whose words are
/// looked up.
final class BenchmarkLanguage {
  const BenchmarkLanguage(this.tag, this.prefixes, this.sentences);
  final String tag;
  final List<String> prefixes;
  final List<String> sentences;
}

/// The default inputs: common words of the four languages of the packs.
const deviceBenchmarkLanguages = [
  BenchmarkLanguage('en', [
    'h', 'ho', 'hou', 'wa', 'wat', 'in', 'inter', 'th', 'be', 'ru', //
  ], [
    'I look at the house every morning.',
    'She is interested in clean water and good books.',
  ]),
  BenchmarkLanguage('vi', [
    'n', 'nh', 'nhà', 'ng', 'người', 'tr', 'đi', 'h', 'học', 'c', //
  ], [
    'Tôi đi học ở trường mỗi ngày.',
    'Người ta ăn cơm với cá và rau.',
  ]),
  BenchmarkLanguage('de', [
    'h', 'ha', 'hau', 'sch', 'schu', 'ver', 'ei', 'ge', 'sp', 'kin', //
  ], [
    'Ich gehe heute mit den Kindern in die Schule.',
    'Das Haus am See ist sehr groß.',
  ]),
  BenchmarkLanguage('zh', [
    '我', '中', '学', '你', '好', '家', '吃', '大', '人', '水', //
  ], [
    '我今天去学校学习中文。',
    '他们在家里吃饭和喝水。',
  ]),
];

/// p95 targets in milliseconds (Platform Requirements 5.12 and 6.12).
const searchTargetMs = 100;
const lookupTargetMs = 50;

/// Latencies of one operation in one language, in microseconds, sorted.
final class BenchmarkRow {
  BenchmarkRow(this.operation, this.language, List<(String, int)> samples,
      this.targetMs)
      : micros = List.unmodifiable([for (final s in samples) s.$2]..sort()),
        slowest = _slowest(samples);
  final String operation;
  final String language;
  final List<int> micros;
  final int targetMs;

  /// The three slowest inputs with their slowest time in ms, slowest first.
  final List<(String, double)> slowest;

  static List<(String, double)> _slowest(List<(String, int)> samples) {
    final worst = <String, int>{};
    for (final (input, us) in samples) {
      if (us > (worst[input] ?? -1)) worst[input] = us;
    }
    final sorted = worst.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in sorted.take(3)) (e.key, e.value / 1000)];
  }

  int get n => micros.length;

  /// Nearest-rank percentile in milliseconds, as the SDK benchmark does.
  double percentileMs(double p) {
    final rank = (p / 100 * n).ceil().clamp(1, n);
    return micros[rank - 1] / 1000;
  }

  double get meanMs => micros.reduce((a, b) => a + b) / n / 1000;
  bool get met => percentileMs(95) <= targetMs;
}

final class BenchmarkReport {
  BenchmarkReport(this.rows, this.skippedLanguages, this.markdown);
  final List<BenchmarkRow> rows;
  /// Languages without results (their packs are not open).
  final List<String> skippedLanguages;
  final String markdown;
}

/// Runs search, autocomplete and lookup through the public SDK on the open
/// packs (release-readiness R8): one warm-up pass, then [passes] measured
/// passes. The Reference_Client may use only `lexicon_sdk`, so this is the
/// SDK-level counterpart of `lexicon_sdk/benchmark/bin/
/// search_lookup_benchmark.dart`, on real data instead of a fixture.
Future<BenchmarkReport> runDeviceBenchmark(
  LexiconSdk sdk, {
  List<BenchmarkLanguage> languages = deviceBenchmarkLanguages,
  int passes = 3,
  String device = '',
  void Function(String status)? onProgress,
}) async {
  final rows = <BenchmarkRow>[];
  final skipped = <String>[];
  for (final lang in languages) {
    final code = LanguageCode(lang.tag);
    onProgress?.call('Preparing ${lang.tag}');

    // Search inputs: the completions of the prefixes.
    final words = <String>{};
    for (final p in lang.prefixes) {
      words.addAll((await sdk.autocomplete(p, sourceLanguage: code))
              .valueOrNull ??
          const []);
    }
    if (words.isEmpty) {
      skipped.add(lang.tag);
      continue;
    }
    // Lookup inputs: every word token of the sentences.
    final lookups = <(Token, String)>[];
    for (final s in lang.sentences) {
      final tokens = (await sdk.tokenize(s, code)).valueOrNull ?? const [];
      for (final t in tokens) {
        // Words only: letters, digits or any non-ASCII character (CJK,
        // Vietnamese), not spaces or punctuation.
        if (RegExp(r'[A-Za-z0-9]|[^\x00-\x7F]').hasMatch(t.text)) {
          lookups.add((t, s));
        }
      }
    }

    final search = <(String, int)>[],
        auto = <(String, int)>[],
        lookup = <(String, int)>[];
    Future<void> pass({required bool measure}) async {
      Future<void> time(List<(String, int)> into, String input,
          Future<Object?> Function() op) async {
        final sw = Stopwatch()..start();
        await op();
        if (measure) into.add((input, sw.elapsedMicroseconds));
      }

      for (final w in words) {
        await time(search, w, () => sdk.search(w, sourceLanguage: code));
      }
      for (final p in lang.prefixes) {
        await time(auto, p, () => sdk.autocomplete(p, sourceLanguage: code));
      }
      for (final (t, s) in lookups) {
        await time(
            lookup,
            t.text,
            () => sdk.lookupToken(
                t,
                s,
                code,
                LookupContext(
                    token: t,
                    surroundingText: s,
                    sourceLanguage: code,
                    kind: LookupContextKind.example)));
      }
    }

    onProgress?.call('Warm-up ${lang.tag}');
    await pass(measure: false);
    for (var i = 1; i <= passes; i++) {
      onProgress?.call('Pass $i of $passes, ${lang.tag}');
      await pass(measure: true);
    }
    rows
      ..add(BenchmarkRow('search', lang.tag, search, searchTargetMs))
      ..add(BenchmarkRow('autocomplete', lang.tag, auto, searchTargetMs));
    if (lookup.isNotEmpty) {
      rows.add(BenchmarkRow('lookup', lang.tag, lookup, lookupTargetMs));
    }
  }
  return BenchmarkReport(rows, skipped, _markdown(rows, skipped, device));
}

String _f(double v) => v.toStringAsFixed(1);

String _markdown(List<BenchmarkRow> rows, List<String> skipped, String device) {
  final b = StringBuffer()
    ..writeln('# Device benchmark (Reference_Client)')
    ..writeln()
    ..writeln('- Date (UTC): ${DateTime.now().toUtc().toIso8601String()}')
    ..writeln('- Device: ${device.isEmpty ? '(not given)' : device}')
    ..writeln('- OS: ${Platform.operatingSystem} '
        '(${Platform.operatingSystemVersion}); '
        '${Platform.numberOfProcessors} processors; '
        'Dart ${Platform.version.split(' ').first}')
    ..writeln()
    ..writeln('| Operation | Language | n | mean ms | p50 ms | p95 ms | '
        'p99 ms | max ms | target p95 | result |')
    ..writeln('|---|---|---|---|---|---|---|---|---|---|');
  for (final r in rows) {
    b.writeln('| ${r.operation} | ${r.language} | ${r.n} | ${_f(r.meanMs)} | '
        '${_f(r.percentileMs(50))} | ${_f(r.percentileMs(95))} | '
        '${_f(r.percentileMs(99))} | ${_f(r.micros.last / 1000)} | '
        '${r.targetMs} ms | ${r.met ? 'met' : 'MISSED'} |');
  }
  b
    ..writeln()
    ..writeln('Slowest inputs (max ms):');
  for (final r in rows) {
    b.writeln('- ${r.operation} ${r.language}: '
        '${[for (final (i, ms) in r.slowest) '"$i" ${_f(ms)}'].join(', ')}');
  }
  if (skipped.isNotEmpty) {
    b
      ..writeln()
      ..writeln('No results (packs not open): ${skipped.join(', ')}.');
  }
  b
    ..writeln()
    ..writeln('Search inputs: the completions of 10 prefixes per language; '
        'lookup: every word of 2 sentences. One warm-up pass, then the '
        'measured passes; the app in the foreground, in process, through '
        'the public SDK.');
  return b.toString();
}
