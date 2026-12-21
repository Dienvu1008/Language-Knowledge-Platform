import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/licenses.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:test/test.dart';

/// Credits of the open packs in the SDK (release-readiness task 2.3, R3).
void main() {
  late Directory tmp;
  late List<File> packs;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('sdk_sources_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers));
    packs = [for (final p in split.packs) p.file];
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('the sources of the open packs, with licenses and pack ids', () async {
    final sdk = (await LexiconSdkBuilder().openPacks(packs: packs)).valueOrNull!;
    addTearDown(sdk.close);
    final sources = (await sdk.dataSources()).valueOrNull!;
    expect(sources, isNotEmpty);
    for (final s in sources) {
      expect(s.packIds, isNotEmpty);
      expect(s.licenseId, isNotEmpty);
    }
    expect({for (final s in sources) s.key}.length, sources.length);
  });

  test('without packs: no sources, not an error', () async {
    final sdk = LexiconSdkBuilder().build();
    addTearDown(sdk.close);
    expect((await sdk.dataSources()).valueOrNull, isEmpty);
  });

  test('license texts: Apache 2.0 with the Noto notice, Unicode', () {
    expect(notoEmojiLicenseText.text, contains('Apache License'));
    expect(notoEmojiLicenseText.text, contains('section 4(b)'));
    expect(unicodeLicenseText.text, contains('UNICODE LICENSE V3'));
    final needed = requiredLicenseTexts([
      DataSource(
          name: 'Noto Emoji',
          kind: 'media',
          licenseId: 'Apache-2.0',
          attribution: 'x'),
    ]);
    expect(needed, [notoEmojiLicenseText]);
    expect(requiredLicenseTexts(const []), isEmpty);
  });
}
