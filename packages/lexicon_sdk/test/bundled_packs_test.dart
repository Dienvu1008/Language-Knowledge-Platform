import 'dart:convert';
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:test/test.dart';

/// `LexiconSdkBuilder.openBundledPacks` (release-readiness task 3, R5).
void main() {
  late Directory tmp;
  late Directory bundle;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('sdk_bundled_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    bundle = Directory('${tmp.path}/bundle');
    await splitRelease(SplitConfig(
        release: release,
        outputDirectory: bundle,
        version: 'p1',
        tierAssignment: tiers));
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('opens the bundle in place; search works', () async {
    final sdk = (await LexiconSdkBuilder().openBundledPacks(
            directory: bundle,
            appVersion: '1.0.0',
            verificationState: File('${tmp.path}/state1.json')))
        .valueOrNull!;
    addTearDown(sdk.close);
    expect(sdk.packProblems, isEmpty);
    expect(sdk.packs, isNotEmpty);
    expect((await sdk.search('house')).valueOrNull, isNotEmpty);
  });

  test('a damaged pack and its dependents are left out and reported',
      () async {
    final dir = Directory('${tmp.path}/damaged')..createSync();
    for (final f in bundle.listSync().whereType<File>()) {
      f.copySync('${dir.path}/${f.uri.pathSegments.last}');
    }
    final catalog = jsonDecode(
        File('${dir.path}/catalog.json').readAsStringSync()) as Map;
    final enCore = (catalog['packs'] as List)
        .cast<Map<String, Object?>>()
        .firstWhere((p) => p['packId'] == 'en-core');
    final f = File('${dir.path}/${enCore['file']}');
    final bytes = f.readAsBytesSync();
    bytes[bytes.length ~/ 2] ^= 0xff;
    f.writeAsBytesSync(bytes);

    final sdk = (await LexiconSdkBuilder().openBundledPacks(
            directory: dir,
            appVersion: '1.0.0',
            verificationState: File('${tmp.path}/state2.json')))
        .valueOrNull!;
    addTearDown(sdk.close);
    final problems = {for (final p in sdk.packProblems) p.packId: p.issue};
    expect(problems['en-core'], BundledPackIssue.damaged);
    expect(problems['en-ext'], BundledPackIssue.dependencyUnavailable);
    expect([for (final p in sdk.packs) p.packId],
        isNot(contains('en-core')));
    expect(sdk.packs, isNotEmpty);
  });

  test('without catalog.json: an error, not a crash', () async {
    final r = await LexiconSdkBuilder().openBundledPacks(
        directory: Directory('${tmp.path}/nothing'),
        appVersion: '1.0.0',
        verificationState: File('${tmp.path}/state3.json'));
    expect(r.isFailure, isTrue);
  });
}
