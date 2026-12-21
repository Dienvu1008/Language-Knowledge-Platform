// release-readiness task 2.4: the credits screen lists the sources of the
// open packs from the SDK only.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:reference_client/reference_client.dart';

void main() {
  late Directory tmp;
  late LexiconSdk sdk;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('client_credits_');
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

  testWidgets('every source of the packs is listed with its license',
      (tester) async {
    final sources =
        (await tester.runAsync(() => sdk.dataSources()))!.valueOrNull!;
    await tester.pumpWidget(MaterialApp(home: CreditsScreen(sdk: sdk)));
    await tester.runAsync(() => Future<void>.delayed(
        const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(sources, isNotEmpty);
    for (final s in sources) {
      expect(find.byKey(Key('credit-${s.key}')), findsOneWidget);
    }
    expect(find.textContaining('License: ${sources.first.licenseId}'),
        findsWidgets);
    expect(find.byKey(const Key('open-license-texts')), findsOneWidget);
  });

  testWidgets('no packs: says so', (tester) async {
    final empty = LexiconSdkBuilder().build();
    addTearDown(empty.close);
    await tester.pumpWidget(MaterialApp(home: CreditsScreen(sdk: empty)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('credits-empty')), findsOneWidget);
  });
}
