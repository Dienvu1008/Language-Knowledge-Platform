import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:glados/glados.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Feature: language-knowledge-platform, Property 12: Exact match outranks non-exact match
  // **Validates: Requirements 5.1**
  Glados2(
    any.nonEmptyList(any.lowercaseLetters),
    any.positiveInt,
    ExploreConfig(numRuns: 100),
  ).test('exact headword match ranks strictly ahead of non-exact results',
      (rawWords, pick) async {
    final words = rawWords.where((w) => w.isNotEmpty).toSet().toList();
    if (words.isEmpty) return;
    final query = words[pick % words.length];

    final db = KnowledgeDatabase.inMemory();
    try {
      await db.customStatement("INSERT INTO language VALUES ('en','English')");
      await db.customStatement(
          "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','T','CC0-1.0','a','en',1,'1','unverified','imported')");
      for (var i = 0; i < words.length; i++) {
        final w = words[i];
        await db.customStatement(
            "INSERT INTO lexeme VALUES ('lex-$i', ?, ?, 'en', 'noun', 'src')",
            [w, w]);
        // The definition mentions the query word so that non-exact
        // (definition) matches also exist for the exact lexeme's neighbours.
        await db.customStatement(
            "INSERT INTO word_sense VALUES ('s-$i', 'lex-$i', ?, 'en', 0, 'src')",
            ['related to $query']);
        await db.customStatement(
            'INSERT INTO lexeme_fts VALUES (?, ?, ?)', ['lex-$i', w, w]);
        await db.customStatement(
            'INSERT INTO lemma_trigram VALUES (?, ?)', ['lex-$i', w]);
        await db.customStatement('INSERT INTO definition_fts VALUES (?, ?)',
            ['s-$i', 'related to $query']);
      }

      final results = await KnowledgeSearchEngine(db).search(query, limit: 100);

      bool isExact(SearchResult r) =>
          r.matchedField == MatchedField.headword &&
          r.matchKind == MatchKind.exact &&
          r.headword == query;

      final exactCount = results.where(isExact).length;
      expect(exactCount, greaterThanOrEqualTo(1),
          reason: 'exact headword "$query" must be returned');
      // Every result before index exactCount is exact; none follow later.
      for (var i = 0; i < results.length; i++) {
        expect(isExact(results[i]), i < exactCount,
            reason: 'result $i (${results[i]}) breaks exact-first ordering '
                'for query "$query"');
      }
    } finally {
      await db.close();
    }
  });
}
