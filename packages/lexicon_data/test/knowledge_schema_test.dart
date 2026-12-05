import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_data/src/knowledge/knowledge_database.dart';
import 'package:test/test.dart';

void main() {
  test('creates all tables, FTS5 tables and indexes', () async {
    final db = KnowledgeDatabase.inMemory();
    addTearDown(db.close);
    final all = (await db.customSelect('SELECT name FROM sqlite_master').get())
        .map((r) => r.read<String>('name'))
        .toSet();
    expect(
      all,
      containsAll([
        'language', 'source_record', 'lexeme', 'lexeme_form', 'word_sense',
        'translation', 'pronunciation', 'example_sentence', 'word_relation',
        'grammar_link', 'media_link', 'media_asset', 'dataset_release',
        'id_remap', 'lexeme_fts', 'translation_fts', 'definition_fts',
        'lemma_trigram', 'idx_lexeme_folded_lemma',
      ]),
    );
    expect(db.schemaVersion, KnowledgeDatabase.knowledgeSchemaVersion);
  });

  test('read-only open rejects writes', () async {
    final dir = Directory.systemTemp.createTempSync('kdb');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/k.sqlite');
    final writer = KnowledgeDatabase(NativeDatabase(file));
    await writer.customSelect('SELECT 1').get();
    await writer.close();

    final ro = KnowledgeDatabase.openReadOnly(file);
    addTearDown(ro.close);
    await expectLater(
      ro.customStatement("INSERT INTO language VALUES ('en','English')"),
      throwsA(anything),
    );
  });
}

