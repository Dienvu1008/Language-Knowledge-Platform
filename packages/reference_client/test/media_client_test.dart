// media task 4.2: the entry shows the first picture of a media pack with
// its credit, and the licenses page lists the media sources.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:reference_client/reference_client.dart';
import 'package:reference_client/src/media_licenses.dart';

const _svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10">'
    '<rect width="10" height="10" fill="#c00"/></svg>';

void main() {
  late Directory tmp;
  late LexiconSdk withMedia;
  late LexiconSdk without;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('client_media_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers));
    final media = await writeMediaPack(
      directory: Directory('${tmp.path}/packs'),
      language: LanguageCode('en'),
      version: 'p1',
      sourceRelease: 's1',
      artworks: [
        MediaPackArtwork(
          mediaAssetId: 'noto-emoji:1f3e0',
          mediaType: 'image/svg+xml',
          bytes: Uint8List.fromList(utf8.encode(_svg)),
          licenseId: 'Apache-2.0',
          credit: 'Noto Emoji by Google, Apache License 2.0',
          sourceReference: 'https://github.com/googlefonts/noto-emoji',
        ),
      ],
      links: [
        MediaPackLink(
            lexemeId: Sample.houseLexeme, mediaAssetId: 'noto-emoji:1f3e0'),
      ],
    );
    final dictionary = [for (final p in split.packs) p.file];
    withMedia = (await LexiconSdkBuilder()
            .openPacks(packs: [...dictionary, media.file]))
        .valueOrNull!;
    without = (await LexiconSdkBuilder().openPacks(packs: dictionary))
        .valueOrNull!;
  });
  tearDownAll(() async {
    await withMedia.close();
    await without.close();
    tmp.deleteSync(recursive: true);
  });

  testWidgets('the picture and its credit under the headword', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LexemeDetailScreen(
            sdk: withMedia, lexemeId: StableId(Sample.houseLexeme))));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('illustration')), findsOneWidget);
    expect(tester.widget(find.byKey(const Key('illustration'))),
        isA<SvgPicture>());
    expect(
        tester.widget<Text>(find.byKey(const Key('illustration-credit'))).data,
        'Picture: Noto Emoji by Google, Apache License 2.0');
  });

  testWidgets('no picture without a media pack', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LexemeDetailScreen(
            sdk: without, lexemeId: StableId(Sample.houseLexeme))));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('illustration')), findsNothing);
    expect(find.byKey(const Key('illustration-credit')), findsNothing);
  });

  testWidgets('the licenses page lists Noto Emoji and Unicode CLDR',
      (tester) async {
    registerMediaLicenses();
    final packages = await tester.runAsync(() async {
      final out = <String>{};
      await for (final e in LicenseRegistry.licenses) {
        out.addAll(e.packages);
      }
      return out;
    });
    expect(packages,
        containsAll(['Noto Emoji (media packs)', 'Unicode CLDR (emoji names)']));
  });
}
