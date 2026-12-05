import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;

/// Small in-memory Knowledge_Database with FTS tables populated the way the
/// import pipeline's Publish stage does (folded columns are pre-folded).
Future<KnowledgeDatabase> buildFixtureDatabase() async {
  final db = KnowledgeDatabase.inMemory();
  const statements = [
    "INSERT INTO language VALUES ('en','English'),('vi','Vietnamese'),('fr','French')",
    "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','Wikt','CC-BY-SA-4.0','attr','en',1,'1','unverified','imported')",
    "INSERT INTO lexeme VALUES ('lex-run','run','run','en','verb','src'),"
        "('lex-runner','runner','runner','en','noun','src'),"
        "('lex-runaway','run away','run away','en','phrasal verb','src'),"
        "('lex-meo','mèo','meo','vi','noun','src')",
    "INSERT INTO word_sense VALUES ('s-run-1','lex-run','to move fast on foot','en',0,'src'),"
        "('s-run-2','lex-run','to jog or sprint','en',1,'src'),"
        "('s-runner','lex-runner','one who runs','en',0,'src'),"
        "('s-runaway','lex-runaway','to flee','en',0,'src'),"
        "('s-meo','lex-meo','a cat','en',0,'src')",
    "INSERT INTO translation (stable_id, word_sense_id, lexeme_id, sense_unknown, target_text, folded_target_text, target_language_code, source_record_id) VALUES "
        "('t1','s-run-1',NULL,0,'chạy','chay','vi','src'),"
        "('t2',NULL,'lex-run',1,'chạy bộ','chay bo','vi','src')",
    "INSERT INTO lexeme_fts VALUES ('lex-run','run','run'),('lex-runner','runner','runner'),('lex-runaway','run away','run away'),('lex-meo','mèo','meo')",
    "INSERT INTO lemma_trigram VALUES ('lex-run','run'),('lex-runner','runner'),('lex-runaway','run away'),('lex-meo','mèo')",
    "INSERT INTO definition_fts VALUES ('s-run-1','to move fast on foot'),('s-run-2','to jog or sprint'),('s-runner','one who runs'),('s-runaway','to flee'),('s-meo','a cat')",
    "INSERT INTO translation_fts VALUES ('t1','chạy','chay'),('t2','chạy bộ','chay bo')",
  ];
  for (final s in statements) {
    await db.customStatement(s);
  }
  return db;
}
