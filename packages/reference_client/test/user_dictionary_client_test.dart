// User dictionary in the Reference_Client (user-dictionary task 8.1,
// Requirement 2.3): add, edit, delete and the "My entry" badge.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:reference_client/reference_client.dart';

void main() {
  late Directory tmp;
  late LexiconSdk sdk;
  late Lexeme entry;
  late WordSense entrySense;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('client_user_dict_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
      release: release,
      outputDirectory: Directory('${tmp.path}/packs'),
      version: '2026.12.12',
      tierAssignment: tiers,
    ));
    sdk = (await LexiconSdkBuilder().openPacks(
            packs: [for (final p in split.packs) p.file],
            userDatabase: File('${tmp.path}/user.sqlite')))
        .valueOrNull!;
    entry = (await sdk.userDictionary.createEntry(
            lemma: 'skibidi', languageCode: 'en', partOfSpeech: 'adj'))
        .valueOrNull!;
    entrySense = (await sdk.userDictionary.addSense(entry.id,
            definition: 'very silly', definitionLanguageCode: 'en'))
        .valueOrNull!;
  });
  tearDownAll(() async {
    await sdk.close();
    tmp.deleteSync(recursive: true);
  });

  /// Whether any visible text (Text or the RichText of TappableText) is [s].
  bool shows(WidgetTester tester, String s) => tester
      .widgetList<RichText>(find.byType(RichText))
      .any((w) => w.text.toPlainText() == s);

  Future<void> showEntry(WidgetTester tester, StableId id) async {
    await tester.pumpWidget(MaterialApp(
        home: LexemeDetailScreen(key: UniqueKey(), sdk: sdk, lexemeId: id)));
    await tester.pumpAndSettle();
  }

  testWidgets('a user entry carries the badge and can lose a meaning',
      (tester) async {
    await showEntry(tester, entry.id);
    expect(find.byKey(const Key('user-entry-badge')), findsOneWidget);
    expect(find.byKey(Key('user-sense-badge-${entrySense.id.value}')),
        findsOneWidget);
    expect(find.byKey(const Key('delete-entry')), findsOneWidget);

    final extra = (await tester.runAsync(() => sdk.userDictionary.addSense(
            entry.id,
            definition: 'temporary',
            definitionLanguageCode: 'en')))!
        .valueOrNull!;
    await showEntry(tester, entry.id);
    expect(shows(tester, 'temporary'), isTrue);
    await tester.tap(find.byKey(Key('delete-sense-${extra.id.value}')));
    await tester.pumpAndSettle();
    expect(shows(tester, 'temporary'), isFalse);
    expect(shows(tester, 'very silly'), isTrue);
  });

  testWidgets('a dataset entry has no badge and takes my meaning',
      (tester) async {
    await showEntry(tester, StableId(Sample.houseLexeme));
    expect(find.byKey(const Key('user-entry-badge')), findsNothing);
    expect(find.byKey(const Key('delete-entry')), findsNothing);

    await tester.tap(find.byKey(const Key('add-meaning')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('user-definition')), 'where my family lives');
    await tester.tap(find.byKey(const Key('user-save')));
    await tester.pumpAndSettle();
    expect(shows(tester, 'where my family lives'), isTrue);
    expect(shows(tester, 'a building to live in'), isTrue);
    expect(shows(tester, 'My meaning'), isTrue);
  });

  testWidgets('an empty meaning is refused with the field error',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: UserEntryScreen(sdk: sdk, lexeme: entry)));
    await tester.tap(find.byKey(const Key('user-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('user-error')), findsOneWidget);
  });

  testWidgets('search offers to add a word it does not find', (tester) async {
    await tester.pumpWidget(MaterialApp(home: SearchScreen(sdk: sdk)));
    expect(find.byKey(const Key('add-word')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('search-field')), 'yeetzzq');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-result')), findsOneWidget);
    expect(find.byKey(const Key('add-word-from-search')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('search-field')), 'skibidi');
    await tester.pumpAndSettle();
    expect(find.byKey(Key('result-${entry.id.value}')), findsOneWidget);
    expect(find.text('My entry'), findsOneWidget);
  });
}
