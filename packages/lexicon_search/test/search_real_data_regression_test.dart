// Regression tests for problems found on the full English-Vietnamese
// release (1.7 million lexemes): unordered fuzzy candidates missed close
// words, equal-distance suggestions ranked acronyms first, autocomplete
// sorted every prefix match, and folded_lemma ranges scanned the table.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';
// ignore: implementation_imports
import 'package:lexicon_search/src/text_folding.dart' show foldDiacritics;
import 'package:test/test.dart';

Future<KnowledgeDatabase> _db(Map<String, String> lemmas) async {
  final db = KnowledgeDatabase.inMemory();
  await db.customStatement(
      "INSERT INTO language VALUES ('en','English'), ('vi','Vietnamese')");
  await db.customStatement(
      "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','T','CC0-1.0','a','en',1,'1','unverified','imported')");
  var i = 0;
  for (final e in lemmas.entries) {
    final id = 'lex-${i++}';
    final folded = foldDiacritics(e.key.toLowerCase());
    await db.customStatement(
        "INSERT INTO lexeme VALUES (?, ?, ?, ?, 'noun', 'src')",
        [id, e.key, folded, e.value]);
    await db.customStatement(
        'INSERT INTO lemma_trigram VALUES (?, ?)', [id, e.key]);
  }
  return db;
}

List<String> _fuzzy(List<SearchResult> rs) => [
      for (final r in rs)
        if (r.matchKind == MatchKind.fuzzy) r.headword,
    ];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a close word is found among more than 500 trigram neighbours',
      () async {
    // 600 lemmas share the trigram "ona" with the query; "dictionary" is
    // one edit away. Unordered candidate retrieval stopped at 500 arbitrary
    // neighbours and missed it.
    final db = await _db({
      for (var i = 0; i < 600; i++) 'xona$i': 'en',
      'dictionary': 'en',
    });
    try {
      final rs = await KnowledgeSearchEngine(db).search('dictonary', limit: 5);
      expect(_fuzzy(rs), contains('dictionary'));
    } finally {
      await db.close();
    }
  });

  test('equal-distance suggestions prefer swapped letters, lowercase words '
      'and the same first letter', () async {
    final db = await _db({
      'ANU': 'en',
      'DNU': 'en',
      'rau': 'vi',
      'run': 'en',
      'Hose': 'en',
      'hose': 'en',
      'house': 'en',
    });
    try {
      final engine = KnowledgeSearchEngine(db);
      expect(_fuzzy(await engine.search('rnu', limit: 5)).first, 'run');
      expect(_fuzzy(await engine.search('hosue', limit: 5)).first, 'house');
    } finally {
      await db.close();
    }
  });

  test('autocomplete reads candidates per language, so one language '
      'cannot crowd out another', () async {
    final db = await _db({
      for (var i = 0; i < 400; i++) 'hoa${i.toString().padLeft(3, '0')}': 'en',
      'hồ': 'vi',
      'họ': 'vi',
    });
    try {
      final suggestions =
          await KnowledgeSearchEngine(db).autocomplete('ho', limit: 4);
      expect(suggestions, containsAll(['hồ', 'họ']));
    } finally {
      await db.close();
    }
  });

  test('headword ranges use the lexeme index without a language filter',
      () async {
    final db = await _db({'house': 'en'});
    try {
      final plan = await db.customSelect(
          'EXPLAIN QUERY PLAN SELECT stable_id FROM lexeme l '
          "WHERE l.folded_lemma >= 'ho' AND l.folded_lemma < 'ho\uffff' "
          'AND l.language_code IN (SELECT code FROM language)').get();
      final detail = plan.map((r) => r.read<String>('detail')).join(' / ');
      expect(detail, contains('idx_lexeme_folded_lemma'));
      expect(detail, isNot(contains('SCAN l ')));
    } finally {
      await db.close();
    }
  });
}