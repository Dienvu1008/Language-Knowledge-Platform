// Regression test found with the real Kaikki Vietnamese release: many
// lemmas share one folded form ("chay" folds 15 lexemes), and the headword
// query used to apply LIMIT before ranking, so the exact match "chạy" was
// cut and never returned. Requirement 5.1.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';
// ignore: implementation_imports
import 'package:lexicon_search/src/text_folding.dart' show foldDiacritics;
import 'package:test/test.dart';

const _collisions = [
  'chay', 'chày', 'cháy', 'chảy', 'chãy', 'chầy', 'chấy', 'chậy', //
  'chạy', 'Chay', 'chayote', 'chaya',
];

Future<KnowledgeDatabase> _db() async {
  final db = KnowledgeDatabase.inMemory();
  await db.customStatement("INSERT INTO language VALUES ('vi','Vietnamese')");
  await db.customStatement(
      "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','T','CC0-1.0','a','vi',1,'1','unverified','imported')");
  for (var i = 0; i < _collisions.length; i++) {
    final w = _collisions[i];
    final folded = foldDiacritics(w.toLowerCase());
    await db.customStatement(
        "INSERT INTO lexeme VALUES ('lex-$i', ?, ?, 'vi', 'verb', 'src')",
        [w, folded]);
    await db.customStatement(
        "INSERT INTO word_sense VALUES ('s-$i', 'lex-$i', ?, 'vi', 0, 'src')",
        ['gloss $i']);
  }
  return db;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('exact match survives the LIMIT when many lemmas share a fold',
      () async {
    final db = await _db();
    try {
      final results =
          await KnowledgeSearchEngine(db).search('chạy', limit: 3);
      expect(results, isNotEmpty);
      expect(results.first.headword, 'chạy');
      expect(results.first.matchKind, MatchKind.exact);
    } finally {
      await db.close();
    }
  });

  test('folded matches still precede prefix matches under a small limit',
      () async {
    final db = await _db();
    try {
      final results = await KnowledgeSearchEngine(db).search('chay', limit: 4);
      final headwordResults =
          results.where((r) => r.matchedField == MatchedField.headword);
      expect(headwordResults.first.matchKind, MatchKind.exact);
      for (final r in headwordResults) {
        expect(r.matchKind, isNot(MatchKind.prefix),
            reason: '${r.headword} is a prefix match but folded-exact '
                'matches were available');
      }
    } finally {
      await db.close();
    }
  });
}
