// chinese-language task 5: segmentation with pack frequencies and
// User_Entries, lookup by Traditional spelling and by character, search by
// Traditional spelling.
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  final zh = LanguageCode('zh');
  var n = 0;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('sdk_chinese');
    await writeChineseSampleRelease(File('${dir.path}/zh.db'));
    await writeChineseSampleRelease(File('${dir.path}/zh_old.db'),
        frequencies: false);
  });
  tearDownAll(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  Future<LexiconSdk> open({String file = 'zh.db', bool user = false}) async {
    final sdk = (await LexiconSdkBuilder().openFiles(
            knowledgeDatabase: File('${dir.path}/$file'),
            userDatabase: user ? File('${dir.path}/user${n++}.sqlite') : null))
        .valueOrNull!;
    addTearDown(sdk.close);
    return sdk;
  }

  Future<List<String>> tokens(LexiconSdk sdk, String text) async =>
      [for (final t in (await sdk.tokenize(text, zh)).valueOrNull!) t.text];

  Future<LookupResult> look(LexiconSdk sdk, String text, String word) async {
    final token = (await sdk.tokenize(text, zh))
        .valueOrNull!
        .firstWhere((t) => t.text == word);
    return (await sdk.lookupToken(
            token,
            text,
            zh,
            LookupContext(
                token: token,
                surroundingText: text,
                sourceLanguage: zh,
                kind: LookupContextKind.example)))
        .valueOrNull!;
  }

  test('text is segmented by the most probable path', () async {
    final sdk = await open();
    expect(await tokens(sdk, '我们研究生命起源。'),
        ['我', '们', '研究', '生命', '起源']);
    expect(await tokens(sdk, '他是研究生'), ['他', '是', '研究生']);
    expect(await tokens(sdk, '在中國學習 Chinese'),
        ['在', '中國', '學習', 'Chinese']);
  });

  test('a pack without word_frequency segments with its lemmas', () async {
    final sdk = await open(file: 'zh_old.db');
    expect(await tokens(sdk, '研究生命起源'), ['研究', '生命', '起源']);
  });

  test('a User_Entry becomes a Word of the segmenter at once', () async {
    final sdk = await open(user: true);
    expect(await tokens(sdk, '研究生命起源'), ['研究', '生命', '起源']);
    final e = await sdk.userDictionary
        .createEntry(lemma: '生命起源', languageCode: 'zh', partOfSpeech: 'noun');
    expect(e.isSuccess, isTrue);
    expect(await tokens(sdk, '研究生命起源'), ['研究', '生命起源']);
    await sdk.userDictionary.deleteEntry(e.valueOrNull!.id);
    expect(await tokens(sdk, '研究生命起源'), ['研究', '生命', '起源']);
  });

  test('the Traditional spelling finds the Word, then its characters',
      () async {
    final sdk = await open();
    final r = await look(sdk, '我在學習', '學習');
    expect([for (final c in r.candidates) c.lexeme.lemma], ['学习', '学', '习']);
    expect([for (final c in r.candidates) c.matchKind], [
      LookupMatchKind.inflectedForm,
      LookupMatchKind.characterPart,
      LookupMatchKind.characterPart,
    ]);
    expect(r.isAmbiguous, isFalse, reason: 'character parts are extra');

    final simplified = await look(sdk, '我在学习', '学习');
    expect([for (final c in simplified.candidates) c.lexeme.id],
        [for (final c in r.candidates) c.lexeme.id]);
    expect(simplified.candidates.first.matchKind, LookupMatchKind.exactLemma);
  });

  test('homographs and a Traditional spelling that is another lemma',
      () async {
    final sdk = await open();
    final xing = await look(sdk, '行', '行');
    expect({for (final c in xing.candidates) c.lexeme.id.value},
        {ChineseSample.xingLexeme, ChineseSample.hangLexeme});
    final qian = await look(sdk, '乾', '乾');
    expect([for (final c in qian.candidates) c.lexeme.id.value],
        containsAll([ChineseSample.qianLexeme, ChineseSample.ganLexeme]));
  });

  test('search finds a Word by its Traditional spelling', () async {
    final sdk = await open();
    final t = (await sdk.search('學習')).valueOrNull!;
    final s = (await sdk.search('学习')).valueOrNull!;
    expect(t.first.lexemeId.value, ChineseSample.xuexiLexeme);
    expect(t.first.headword, '学习');
    expect(t.first.matchKind, MatchKind.exact);
    expect(s.first.lexemeId, t.first.lexemeId);
    final prefix = (await sdk.search('學')).valueOrNull!;
    expect({for (final r in prefix) r.lexemeId.value},
        containsAll(['l_xue', ChineseSample.xuexiLexeme]));
  });
}
