// Task 19.1: the SDK hands the release's multiword headwords to the
// tokenizers, so "look up" and "xe đạp" stay one token (Requirement 6.4).
import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:test/test.dart';

const _statements = [
  "INSERT INTO language VALUES ('en','English'),('vi','Vietnamese')",
  "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','Wikt','CC-BY-SA-4.0','a','en',1,'1','unverified','imported')",
  "INSERT INTO lexeme VALUES ('l1','look up','look up','en','verb','src')",
  "INSERT INTO lexeme VALUES ('l2','look','look','en','verb','src')",
  "INSERT INTO lexeme VALUES ('l3','Ice Age','ice age','en','noun','src')",
  "INSERT INTO lexeme VALUES ('l4','xe đạp','xe dap','vi','noun','src')",
  "INSERT INTO lexeme VALUES ('l5','xe','xe','vi','noun','src')",
  "INSERT INTO word_sense VALUES ('s1','l1','to search for information','en',0,'src')",
  "INSERT INTO word_sense VALUES ('s4','l4','bicycle','en',0,'src')",
];

void main() {
  late Directory dir;
  late File kFile;
  final en = LanguageCode('en');
  final vi = LanguageCode('vi');

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('sdk_multiword');
    kFile = File('${dir.path}/knowledge.db');
    final db = KnowledgeDatabase(NativeDatabase(kFile));
    for (final s in _statements) {
      await db.customStatement(s);
    }
    await db.close();
  });
  tearDown(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  Future<List<String>> tokens(
          LexiconSdk sdk, String text, LanguageCode l) async =>
      [for (final t in (await sdk.tokenize(text, l)).valueOrNull!) t.text];

  test('multiword headwords from the database become single tokens', () async {
    final sdk = (await LexiconSdkBuilder().openFiles(knowledgeDatabase: kFile))
        .valueOrNull!;
    addTearDown(sdk.close);
    expect(await tokens(sdk, 'Please look up the word.', en),
        ['Please', 'look up', 'the', 'word']);
    // Headwords are matched after normalization (case).
    expect(await tokens(sdk, 'The ice age ended.', en),
        ['The', 'ice age', 'ended']);
    expect(await tokens(sdk, 'Tôi đi xe đạp.', vi), ['Tôi', 'đi', 'xe đạp']);
    // Words that only share a first word are not merged.
    expect(await tokens(sdk, 'xe buýt', vi), ['xe', 'buýt']);
  });

  test('a multiword token resolves to the multiword lexeme', () async {
    final sdk = (await LexiconSdkBuilder().openFiles(knowledgeDatabase: kFile))
        .valueOrNull!;
    addTearDown(sdk.close);
    const text = 'Tôi đi xe đạp.';
    final token = (await sdk.tokenize(text, vi))
        .valueOrNull!
        .firstWhere((t) => t.text == 'xe đạp');
    final r = (await sdk.lookupToken(
            token,
            text,
            vi,
            LookupContext(
                token: token,
                surroundingText: text,
                sourceLanguage: vi,
                kind: LookupContextKind.example)))
        .valueOrNull!;
    expect(r.candidates.first.lexeme.lemma, 'xe đạp');
  });

  test('loading can be turned off', () async {
    final sdk = (await LexiconSdkBuilder()
            .openFiles(knowledgeDatabase: kFile, loadMultiwordHeadwords: false))
        .valueOrNull!;
    addTearDown(sdk.close);
    expect(await tokens(sdk, 'look up', en), ['look', 'up']);
  });
}
