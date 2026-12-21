// release-readiness R6 (way A): on Linux there is no device voice; the
// speaker on a word without a recording says so.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:reference_client/reference_client.dart';

import 'linux_tts_fixture.dart';

void main() {
  late Directory tmp;
  late LexiconSdk sdk;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('client_linux_tts_');
    sdk = await openLinuxSdk(tmp, (_) {});
  });
  tearDownAll(() async {
    await sdk.close();
    tmp.deleteSync(recursive: true);
  });

  testWidgets('the speaker on a word without a recording shows a message',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LexemeDetailScreen(
            sdk: sdk, lexemeId: StableId(Sample.nhaLexeme))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('speak-headword')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('No voice is installed'), findsOneWidget);
  });
}
