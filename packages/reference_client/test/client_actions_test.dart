// release-readiness R8 (Platform 17.3): the Reference_Client's TTS, save
// and history actions, tapped in widgets over the sample packs and a real
// User_Database.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:reference_client/reference_client.dart';

final class _Native implements NativeOsTtsProvider {
  final spoken = <String>[];
  @override
  String get name => 'native';
  @override
  bool get isCloud => false;
  @override
  bool get isEnabled => true;
  @override
  Future<bool> canSpeak(String text, LanguageCode language) async => true;
  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    spoken.add(text);
    return const Success(null);
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => [
        Voice(id: 'v', name: 'v', language: language, providerName: name),
      ];
}

void main() {
  late Directory tmp;
  late LexiconSdk sdk;
  final native = _Native();

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('client_actions_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers));
    sdk = (await (LexiconSdkBuilder()..withTtsProviders(native: native))
            .openPacks(
                packs: [for (final p in split.packs) p.file],
                userDatabase: File('${tmp.path}/user.sqlite')))
        .valueOrNull!;
    // Drift opens a database on first use, in the zone of that call. Open
    // both here, outside any test's fake clock; otherwise the second test
    // talks to a connection bound to the first test's zone and hangs.
    await sdk.learning.listSavedItems();
    await sdk.search('house', sourceLanguage: LanguageCode('en'));
  });
  tearDownAll(() async {
    await sdk.close();
    tmp.deleteSync(recursive: true);
  });

  // The User_Database answers outside the test's fake clock, so a loading
  // spinner would keep pumpAndSettle waiting: let real time pass and pump
  // until no spinner is left.
  Future<void> settleIo(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
      // Actions chain several database calls; give them a few rounds.
      if (i >= 10 &&
          find.byType(CircularProgressIndicator).evaluate().isEmpty) {
        break;
      }
    }
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> openDetail(WidgetTester tester, String lexemeId) async {
    await tester.pumpWidget(MaterialApp(
        // A new key per entry, so the screen's State is not reused.
        home: LexemeDetailScreen(
            key: ValueKey(lexemeId),
            sdk: sdk,
            lexemeId: StableId(lexemeId))));
    await settleIo(tester);
  }

  // One test for the three actions: with the shared SDK over files, writes
  // started from widgets in a second testWidgets of this file never reach
  // the User_Database (whichever test runs first passes).
  testWidgets('speak, save, look up a word, open it from the history',
      (tester) async {
    // TTS: the speaker speaks the headword with the device voice.
    await openDetail(tester, Sample.houseLexeme);
    await tester.tap(find.byKey(const Key('speak-headword')));
    await settleIo(tester);
    expect(native.spoken, ['house']);
    expect(find.byType(SnackBar), findsNothing);

    // Save: the sense goes into "My words".
    final save = find.byKey(const Key('save-${Sample.houseSense}'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await settleIo(tester);

    final (items, collections) = (await tester.runAsync(() async => (
          (await sdk.learning.listSavedItems()).valueOrNull!,
          (await sdk.learning.listCollections()).valueOrNull!,
        )))!;
    expect(items.single.wordSenseId.value, Sample.houseSense);
    expect(items.single.headwordSnapshot, 'house');
    final myWords = collections.singleWhere((c) => c.name == 'My words');
    final inIt = (await tester
        .runAsync(() => sdk.learning.getCollectionItems(myWords.id)))!;
    expect(inIt.valueOrNull!.single.id, items.single.id);
    expect(find.text('Saved to "My words"'), findsOneWidget);

    // History: a word tapped in an example is recorded and opens again.
    await openDetail(tester, Sample.lookLexeme);
    await tester.tapOnText(find.textRange.ofSubstring('house').first);
    await settleIo(tester);
    expect(find.byKey(const Key('lookup-sheet')), findsOneWidget);

    await tester.pumpWidget(MaterialApp(home: HistoryScreen(sdk: sdk)));
    await settleIo(tester);
    final entries =
        (await tester.runAsync(() => sdk.learning.getLookupHistory()))!
            .valueOrNull!;
    expect(entries.single.queryText, 'house');
    final tile = find.byKey(Key('history-${entries.single.id.value}'));
    expect(tile, findsOneWidget);

    await tester.tap(tile);
    await settleIo(tester);
    expect(find.byType(LexemeDetailScreen), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('headword'))).data,
        startsWith('house'));
  });
}
