// Language packs task 6.1: the Reference_Client shows the same entry over
// the unsplit release and over its Pack_Set (Requirement 4.2).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:reference_client/reference_client.dart';

void main() {
  late Directory tmp;
  late LexiconSdk single;
  late LexiconSdk packed;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('client_packs_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
      release: release,
      outputDirectory: Directory('${tmp.path}/packs'),
      version: '2026.12.11',
      tierAssignment: tiers,
    ));
    single = (await LexiconSdkBuilder().openFiles(knowledgeDatabase: release))
        .valueOrNull!;
    packed = (await LexiconSdkBuilder()
            .openPacks(packs: [for (final p in split.packs) p.file]))
        .valueOrNull!;
  });
  tearDownAll(() async {
    await single.close();
    await packed.close();
    tmp.deleteSync(recursive: true);
  });

  Future<List<String>> shownTexts(WidgetTester tester, LexiconSdk sdk) async {
    await tester.pumpWidget(MaterialApp(
        home: LexemeDetailScreen(
            key: UniqueKey(),
            sdk: sdk,
            lexemeId: StableId(Sample.houseLexeme))));
    await tester.pumpAndSettle();
    return [
      for (final w in tester.widgetList<RichText>(find.byType(RichText)))
        w.text.toPlainText(),
    ];
  }

  testWidgets('the house entry is identical over one file and a Pack_Set',
      (tester) async {
    final fromFile = await shownTexts(tester, single);
    final fromPacks = await shownTexts(tester, packed);
    expect(fromFile, contains('house (noun)'));
    expect(fromFile.any((t) => t.contains('I look at the house.')), isTrue);
    expect(fromFile.any((t) => t.contains('Tôi nhìn ngôi nhà.')), isTrue);
    expect(fromPacks, fromFile);
  });
}
