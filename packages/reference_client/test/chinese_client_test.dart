// chinese-language task 5.4: the Simplified headword with its pinyin and
// Traditional spelling under it.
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
    tmp = Directory.systemTemp.createTempSync('client_chinese_');
    final file = File('${tmp.path}/zh.sqlite');
    await writeChineseSampleRelease(file);
    sdk = (await LexiconSdkBuilder().openFiles(knowledgeDatabase: file))
        .valueOrNull!;
  });
  tearDownAll(() async {
    await sdk.close();
    tmp.deleteSync(recursive: true);
  });

  testWidgets('headword, pinyin and Traditional spelling', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LexemeDetailScreen(
            sdk: sdk, lexemeId: StableId(ChineseSample.xuexiLexeme))));
    await tester.pumpAndSettle();

    final headword =
        tester.widget<Text>(find.byKey(const Key('headword'))).data;
    expect(headword, '学习', reason: 'no "(unknown)" part of speech');
    expect(tester.widget<Text>(find.byKey(const Key('romanization'))).data,
        'xuéxí');
    expect(tester.widget<Text>(find.byKey(const Key('traditional'))).data,
        'Traditional: 學習');
  });
}
