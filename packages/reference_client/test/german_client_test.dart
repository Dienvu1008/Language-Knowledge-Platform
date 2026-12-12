// german-language task 4.2: translations grouped by language in
// Display_Languages order, indirect ones marked; compound parts in the
// Lookup sheet.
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
    tmp = Directory.systemTemp.createTempSync('client_german_');
    final file = File('${tmp.path}/de.sqlite');
    await writeGermanSampleRelease(file);
    sdk = (await LexiconSdkBuilder().openFiles(knowledgeDatabase: file))
        .valueOrNull!;
  });
  tearDownAll(() async {
    await sdk.close();
    tmp.deleteSync(recursive: true);
  });

  testWidgets('Vietnamese first, through English, then English; English only',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LexemeDetailScreen(
            sdk: sdk, lexemeId: StableId(GermanSample.hausLexeme))));
    await tester.pumpAndSettle();

    const sense = GermanSample.hausSense;
    final vi = find.byKey(const Key('translations-$sense-vi'));
    final en = find.byKey(const Key('translations-$sense-en'));
    expect(vi, findsOneWidget);
    expect(en, findsOneWidget);
    expect(tester.getTopLeft(vi).dy, lessThan(tester.getTopLeft(en).dy));
    expect(
        find.byKey(const Key('indirect-translation-${GermanSample.houseToNha}')),
        findsOneWidget);
    expect(find.text('via English: a building to live in'), findsOneWidget);
    expect(find.byKey(const Key('translation-t1')), findsOneWidget);

    // English only: no indirect translation is shown. (One test: a second
    // testWidgets on the same open SDK does not settle.)
    await tester.pumpWidget(MaterialApp(
        home: LexemeDetailScreen(
            key: UniqueKey(),
            sdk: sdk,
            lexemeId: StableId(GermanSample.hausLexeme),
            displayLanguages: const ['en'])));
    await tester.pumpAndSettle();
    expect(find.textContaining('via English'), findsNothing);
    expect(find.byKey(const Key('translation-t1')), findsOneWidget);
  });
}
