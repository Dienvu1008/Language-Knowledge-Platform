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

  // A word in more definitions than definitionRankLimit is not ranked by
  // bm25 (release-readiness, cause A): the definition matches are still
  // there, the language filter holds and the exact headword stays first.
  test('a word too common to rank still finds definitions, headword first',
      () async {
    final db = await _db();
    addTearDown(db.close);
    final ranked = await KnowledgeSearchEngine(db).search('water', limit: 10);
    final unranked = await KnowledgeSearchEngine(db, definitionRankLimit: 100)
        .search('water', limit: 10);
    expect(unranked.first.headword, 'water');
    expect(unranked.first.matchKind, MatchKind.exact);
    expect(unranked, hasLength(10));
    expect(
        unranked.skip(1).every((r) => r.matchedField == MatchedField.definition),
        isTrue);
    expect(ranked.first.stableId, unranked.first.stableId);

    final vi = await KnowledgeSearchEngine(db, definitionRankLimit: 100)
        .search('water', sourceLanguage: LanguageCode('vi'), limit: 10);
    expect(vi, isNotEmpty);
    expect(vi.every((x) => x.languageCode.tag == 'vi'), isTrue);
  });

  test('at or below the limit the definition matches are ranked as before',
      () async {
    final db = await _db();
    addTearDown(db.close);
    // 601 senses mention "water".
    final atLimit = await KnowledgeSearchEngine(db, definitionRankLimit: 601)
        .search('water', limit: 10);
    final byDefault = await KnowledgeSearchEngine(db).search('water', limit: 10);
    expect([for (final r in atLimit) r.stableId],
        [for (final r in byDefault) r.stableId]);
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
