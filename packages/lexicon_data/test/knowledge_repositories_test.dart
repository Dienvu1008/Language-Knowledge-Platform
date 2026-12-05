import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:test/test.dart';

void main() {
  late KnowledgeRepositories repos;

  setUp(() async {
    final db = KnowledgeDatabase.inMemory();
    for (final s in [
      "INSERT INTO language VALUES ('en','English'),('vi','Vietnamese')",
      "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin, update_history) VALUES ('src1','Wikt','CC-BY-SA','attr','en',1700000000,'1.0','unverified','imported','[{\"datasetVersion\":\"1.0\",\"changeSummary\":\"init\",\"timestamp\":1700000000}]')",
      "INSERT INTO lexeme VALUES ('lex1','run','run','en','verb','src1'),('lex2','running','running','en','noun','src1')",
      "INSERT INTO lexeme_form VALUES ('f1','lex1','ran','inflection')",
      "INSERT INTO word_sense VALUES ('s2','lex1','to move fast','en',1,'src1'),('s1','lex1','to jog','en',0,'src1')",
      "INSERT INTO translation (stable_id, word_sense_id, lexeme_id, sense_unknown, target_text, folded_target_text, target_language_code, source_record_id) VALUES ('t1','s1',NULL,0,'chạy','chay','vi','src1'),('t2',NULL,'lex1',1,'chạy bộ','chay bo','vi','src1')",
      "INSERT INTO pronunciation VALUES ('p1','lex1',NULL,'rʌn','US',NULL,'src1')",
      "INSERT INTO example_sentence VALUES ('e1','s1','lex1','I run daily.','en','src1')",
      "INSERT INTO word_relation VALUES ('r1','lex1','lex2','derivation','src1')",
      "INSERT INTO media_asset VALUES ('m1','image','CC0','a','ref')",
      "INSERT INTO media_link VALUES ('lex1','m1')",
    ]) {
      await db.customStatement(s);
    }
    repos = (await KnowledgeRepositories.fromDatabase(db)).valueOrNull!;
    addTearDown(repos.close);
  });

  test('lexeme lookups, forms, media and provenance', () async {
    final l = (await repos.lexemes.getById(StableId('lex1')))!;
    expect(l.lemma, 'run');
    expect(l.languageCode, LanguageCode('en'));
    expect(l.media.single.id, StableId('m1'));
    expect(await repos.lexemes.getById(StableId('nope')), isNull);
    expect((await repos.lexemes.findByLemma('run')).length, 1);
    expect(
        await repos.lexemes
            .findByLemma('run', languageCode: LanguageCode('vi')),
        isEmpty);
    expect((await repos.lexemes.getForms(StableId('lex1'))).single.kind,
        LexemeFormKind.inflection);
    expect((await repos.lexemes.findByForm('ran')).single.id, StableId('lex1'));
    final src = (await repos.lexemes.getSourceRecord(StableId('src1')))!;
    expect(src.provenance.updateHistory.single.changeSummary, 'init');
    expect(src.provenance.contentOrigin, ContentOrigin.imported);
  });

  test('senses ordered; translations keep sense/lexeme link', () async {
    final senses = await repos.wordSenses.getByLexeme(StableId('lex1'));
    expect(senses.map((s) => s.id.value), ['s1', 's2']);
    final bySense = await repos.translations.getByWordSense(StableId('s1'));
    expect(bySense.single.senseUnknown, isFalse);
    expect(bySense.single.lexemeId, isNull);
    final byLex = await repos.translations.getByLexeme(StableId('lex1'));
    expect(byLex.single.senseUnknown, isTrue);
    expect(byLex.single.wordSenseId, isNull);
  });

  test('pronunciations, examples, relations', () async {
    expect((await repos.pronunciations.getByLexeme(StableId('lex1'))).single.ipa,
        'rʌn');
    expect((await repos.examples.getByWordSense(StableId('s1'))).single.text,
        'I run daily.');
    expect(
        (await repos.wordRelations.getFromLexeme(StableId('lex1'),
                type: WordRelationType.derivation))
            .single
            .toLexemeId,
        StableId('lex2'));
    expect(
        await repos.wordRelations
            .getFromLexeme(StableId('lex1'), type: WordRelationType.synonym),
        isEmpty);
  });

  test('missing file returns DatabaseOpenError', () async {
    final r = await KnowledgeRepositories.openReadOnly(
        File('${Directory.systemTemp.path}/does_not_exist_k.sqlite'));
    expect(r.errorOrNull, isA<DatabaseOpenError>());
  });
}
