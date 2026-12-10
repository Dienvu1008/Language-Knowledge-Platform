import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:test/test.dart';

/// PM-1 Requirement 6.2, 6.4: lexeme examples, sentence translations and
/// per-sentence attribution through the SDK.
const _statements = [
  "INSERT INTO language VALUES ('en','English'),('vi','Vietnamese')",
  "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES "
      "('src','Wikt','CC-BY-SA-4.0','From Wiktionary','en',1,'1','unverified','imported'),"
      "('t1','tatoeba','CC-BY-2.0-FR','Tatoeba sentence #1 by ann','en',1,'1','unverified','imported'),"
      "('t2','tatoeba','CC0-1.0','Tatoeba sentence #2, CC0 1.0.','vi',1,'1','unverified','imported')",
  "INSERT INTO lexeme VALUES ('lex-house','house','house','en','noun','src'),('lex-nha','nhà','nha','vi','noun','src')",
  "INSERT INTO word_sense VALUES ('s1','lex-house','a building','en',0,'src')",
  "INSERT INTO lexeme_fts VALUES ('lex-house','house','house')",
  "INSERT INTO lemma_trigram VALUES ('lex-house','house')",
  "INSERT INTO example_sentence VALUES ('e1',NULL,NULL,'My house is big.','en','t1'),('e2',NULL,NULL,'Nhà tôi to.','vi','t2')",
  "INSERT INTO example_link VALUES ('e1','lex-house',1),('e2','lex-nha',1)",
  "INSERT INTO example_translation VALUES ('e1','e2'),('e2','e1')",
];

void main() {
  late Directory dir;
  late File kFile;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('sdk_examples');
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

  test('examples of a lexeme with translations and their own attribution',
      () async {
    final sdk =
        (await LexiconSdkBuilder().openFiles(knowledgeDatabase: kFile))
            .valueOrNull!;
    addTearDown(sdk.close);

    final ex = (await sdk.knowledge.getExamplesOfLexeme(StableId('lex-house')))
        .valueOrNull!;
    expect(ex.single.text, 'My house is big.');
    expect(ex.single.lexemeId, StableId('lex-house'));

    final tr = (await sdk.knowledge.getTranslationsOfExample(ex.single.id))
        .valueOrNull!;
    expect(tr.single.text, 'Nhà tôi to.');
    expect(tr.single.languageCode, LanguageCode('vi'));

    final a = (await sdk.attributionForSourceRecord(ex.single.sourceRecordId))
        .valueOrNull!;
    expect(a.licenseId, 'CC-BY-2.0-FR');
    expect(a.text, 'Tatoeba sentence #1 by ann');
    final b = (await sdk.attributionForSourceRecord(tr.single.sourceRecordId))
        .valueOrNull!;
    expect(b.licenseId, 'CC0-1.0');
  });

  test('without repositories the new reads are unavailable, not thrown',
      () async {
    final sdk = LexiconSdkBuilder().build();
    expect(
        (await sdk.knowledge.getExamplesOfLexeme(StableId('x'))).errorOrNull,
        isA<CapabilityUnavailableError>());
    expect(
        (await sdk.knowledge.getTranslationsOfExample(StableId('x')))
            .errorOrNull,
        isA<CapabilityUnavailableError>());
  });
}
