// Task 19.3: translation and definition matches are ranked inside FTS5 and
// capped before joining, and the trigram fuzzy step is skipped for phrases.
// Exact headword matches must keep ranking first (Requirements 5.1, 5.8).
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';
import 'package:test/test.dart';

Future<KnowledgeDatabase> _db() async {
  final db = KnowledgeDatabase.inMemory();
  await db.customStatement(
      "INSERT INTO language VALUES ('en','English'), ('vi','Vietnamese')");
  await db.customStatement(
      "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','T','CC0-1.0','a','en',1,'1','unverified','imported')");
  Future<void> lexeme(
      String id, String lemma, String lang, String gloss) async {
    await db.customStatement(
        "INSERT INTO lexeme VALUES (?, ?, ?, ?, 'noun', 'src')",
        [id, lemma, lemma.toLowerCase(), lang]);
    await db.customStatement(
        "INSERT INTO word_sense VALUES (?, ?, ?, 'en', 0, 'src')",
        ['s-$id', id, gloss]);
    await db.customStatement(
        'INSERT INTO definition_fts VALUES (?, ?)', ['s-$id', gloss]);
    await db.customStatement(
        'INSERT INTO lemma_trigram VALUES (?, ?)', [id, lemma]);
  }

  await lexeme('water', 'water', 'en', 'A clear liquid.');
  // 600 senses mention "water": far more than the FTS candidate cap.
  for (var i = 0; i < 600; i++) {
    await lexeme('w$i', 'word$i', i.isEven ? 'en' : 'vi',
        'Something to do with water, sort $i.');
  }
  return db;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('the exact headword ranks first when definitions match everywhere',
      () async {
    final db = await _db();
    addTearDown(db.close);
    final r = await KnowledgeSearchEngine(db).search('water', limit: 10);
    expect(r.first.headword, 'water');
    expect(r.first.matchKind, MatchKind.exact);
    expect(r, hasLength(10));
  });

  test('capped definition matches still honour the language filter', () async {
    final db = await _db();
    addTearDown(db.close);
    final r = await KnowledgeSearchEngine(db)
        .search('water', sourceLanguage: LanguageCode('vi'), limit: 10);
    expect(r, isNotEmpty);
    expect(r.every((x) => x.languageCode.tag == 'vi'), isTrue);
  });

  test('a one-edit typo in a phrase is still suggested', () async {
    final db = KnowledgeDatabase.inMemory();
    addTearDown(db.close);
    await db.customStatement("INSERT INTO language VALUES ('en','English')");
    await db.customStatement(
        "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','T','CC0-1.0','a','en',1,'1','unverified','imported')");
    await db.customStatement(
        "INSERT INTO lexeme VALUES ('l', 'look up', 'look up', 'en', 'verb', 'src')");
    await db
        .customStatement("INSERT INTO lemma_trigram VALUES ('l', 'look up')");
    final r = await KnowledgeSearchEngine(db).search('lok up', limit: 5);
    expect(r.map((x) => x.headword), contains('look up'));
  });
}
