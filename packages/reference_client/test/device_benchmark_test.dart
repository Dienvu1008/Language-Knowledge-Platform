// release-readiness R8: the device benchmark runs through the SDK on the
// open packs and reports every operation per language.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:reference_client/reference_client.dart';

void main() {
  late Directory tmp;
  late LexiconSdk sdk;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('client_bench_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers));
    sdk = (await LexiconSdkBuilder()
            .openPacks(packs: [for (final p in split.packs) p.file]))
        .valueOrNull!;
  });
  tearDownAll(() async {
    await sdk.close();
    tmp.deleteSync(recursive: true);
  });

  test('rows per operation and language; languages without packs skipped',
      () async {
    final progress = <String>[];
    final report = await runDeviceBenchmark(sdk,
        languages: const [
          BenchmarkLanguage('en', ['ho', 'lo'], ['I look at the house.']),
          BenchmarkLanguage('de', ['ha'], ['Das Haus.']),
        ],
        passes: 2,
        device: 'test device',
        onProgress: progress.add);

    expect([for (final r in report.rows) '${r.operation} ${r.language}'],
        ['search en', 'autocomplete en', 'lookup en']);
    final search = report.rows.first;
    // Every completion of the prefixes, twice.
    final completions = {
      for (final p in ['ho', 'lo'])
        ...(await sdk.autocomplete(p, sourceLanguage: LanguageCode('en')))
            .valueOrNull!,
    };
    expect(completions, containsAll(['house', 'look']));
    expect(search.n, 2 * completions.length);
    expect(report.rows[1].n, 4);
    // I, look, at, the, house: every word token, twice.
    expect(report.rows[2].n, 10);
    expect(search.percentileMs(95), greaterThanOrEqualTo(search.percentileMs(50)));
    expect(report.skippedLanguages, ['de']);
    expect(progress, contains('Pass 2 of 2, en'));
    expect(report.markdown, contains('- Device: test device'));
    expect(report.markdown, contains('| search | en | ${search.n} |'));
    expect(report.markdown, contains('No results (packs not open): de.'));
    // Slowest inputs: at most three, each an input of that operation.
    expect(search.slowest.length, inInclusiveRange(1, 3));
    expect(completions, containsAll(search.slowest.map((s) => s.$1)));
    expect(report.markdown, contains('- search en: "'));
  });
}
