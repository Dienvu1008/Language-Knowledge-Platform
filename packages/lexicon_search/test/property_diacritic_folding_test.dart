import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';

/// Vietnamese letters (NFC) paired with their diacritic-stripped base letter.
/// Kept independent of the engine's folding so it acts as an oracle.
const _pairs = <(String, String)>[
  ('à', 'a'), ('á', 'a'), ('ả', 'a'), ('ã', 'a'), ('ạ', 'a'),
  ('ă', 'a'), ('ằ', 'a'), ('ắ', 'a'), ('â', 'a'), ('ầ', 'a'), ('ấ', 'a'),
  ('è', 'e'), ('é', 'e'), ('ẻ', 'e'), ('ẽ', 'e'), ('ẹ', 'e'),
  ('ê', 'e'), ('ề', 'e'), ('ế', 'e'),
  ('ì', 'i'), ('í', 'i'), ('ỉ', 'i'), ('ĩ', 'i'), ('ị', 'i'),
  ('ò', 'o'), ('ó', 'o'), ('ỏ', 'o'), ('õ', 'o'), ('ọ', 'o'),
  ('ô', 'o'), ('ồ', 'o'), ('ố', 'o'), ('ơ', 'o'), ('ờ', 'o'), ('ớ', 'o'),
  ('ù', 'u'), ('ú', 'u'), ('ủ', 'u'), ('ũ', 'u'), ('ụ', 'u'),
  ('ư', 'u'), ('ừ', 'u'), ('ứ', 'u'),
  ('ỳ', 'y'), ('ý', 'y'), ('ỷ', 'y'), ('ỹ', 'y'), ('ỵ', 'y'),
  ('đ', 'd'),
  ('b', 'b'), ('c', 'c'), ('m', 'm'), ('n', 'n'), ('t', 't'), ('h', 'h'),
];

/// Builds a word from letter indexes; guarantees at least one diacritic letter.
({String accented, String plain}) _word(List<int> idx) {
  final letters = [for (final i in idx) _pairs[i % _pairs.length]];
  // Force a diacritic letter so accented != plain.
  letters.add(_pairs[idx.fold<int>(0, (a, b) => a + b) % 50]);
  return (
    accented: letters.map((p) => p.$1).join(),
    plain: letters.map((p) => p.$2).join(),
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Feature: language-knowledge-platform, Property 15: Diacritic folding matches both forms
  // **Validates: Requirements 5.6, 5.7**
  Glados(
    any.nonEmptyList(any.intInRange(0, 1000)),
    ExploreConfig(numRuns: 100),
  ).test('stripped query finds the accented headword and translation; '
      'exact-diacritic match ranks first', (idx) async {
    final w = _word(idx.take(6).toList());
    if (w.accented == w.plain) return;

    final db = KnowledgeDatabase.inMemory();
    try {
      await db.customStatement(
          "INSERT INTO language VALUES ('en','English'),('vi','Vietnamese')");
      await db.customStatement(
          "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','T','CC0-1.0','a','en',1,'1','unverified','imported')");
      // lex-acc: accented Vietnamese headword. lex-plain: a distinct headword
      // spelled exactly like the stripped form.
      for (final (id, lemma, folded) in [
        ('lex-acc', w.accented, w.plain),
        ('lex-plain', w.plain, w.plain),
      ]) {
        await db.customStatement(
            "INSERT INTO lexeme VALUES (?, ?, ?, 'vi', 'noun', 'src')",
            [id, lemma, folded]);
        await db.customStatement(
            'INSERT INTO lexeme_fts VALUES (?, ?, ?)', [id, lemma, folded]);
        await db.customStatement(
            'INSERT INTO lemma_trigram VALUES (?, ?)', [id, lemma]);
      }
      // An English lexeme whose Vietnamese translation carries diacritics.
      await db.customStatement(
          "INSERT INTO lexeme VALUES ('lex-en','zzword','zzword','en','noun','src')");
      await db.customStatement(
          "INSERT INTO lexeme_fts VALUES ('lex-en','zzword','zzword')");
      await db.customStatement(
          "INSERT INTO lemma_trigram VALUES ('lex-en','zzword')");
      await db.customStatement(
          "INSERT INTO translation (stable_id, word_sense_id, lexeme_id, sense_unknown, target_text, folded_target_text, target_language_code, source_record_id) VALUES ('t1',NULL,'lex-en',1,?,?,'vi','src')",
          [w.accented, w.plain]);
      await db.customStatement(
          'INSERT INTO translation_fts VALUES (?, ?, ?)',
          ['t1', w.accented, w.plain]);

      final engine = KnowledgeSearchEngine(db);

      // 5.6: the stripped form returns the accented record (headword and
      // translation owner).
      final stripped = await engine.search(w.plain, limit: 100);
      expect(
          stripped.any((r) =>
              r.stableId == StableId('lex-acc') &&
              r.matchedField == MatchedField.headword),
          isTrue,
          reason: 'stripped "${w.plain}" must find headword "${w.accented}"');
      expect(
          stripped.any((r) =>
              r.stableId == StableId('lex-en') &&
              r.matchedField == MatchedField.translation),
          isTrue,
          reason: 'stripped "${w.plain}" must find translation "${w.accented}"');

      // 5.7: querying the accented form ranks the exact-diacritic match
      // ahead of the folded-only match.
      final accented = await engine.search(w.accented, limit: 100);
      final accIdx = accented.indexWhere((r) =>
          r.stableId == StableId('lex-acc') &&
          r.matchedField == MatchedField.headword);
      final plainIdx = accented.indexWhere((r) =>
          r.stableId == StableId('lex-plain') &&
          r.matchedField == MatchedField.headword);
      expect(accIdx, isNot(-1));
      expect(plainIdx, isNot(-1),
          reason: 'folded-only match must still be returned');
      expect(accIdx, lessThan(plainIdx),
          reason: 'exact-diacritic "${w.accented}" must precede "${w.plain}"');
      expect(accented[accIdx].matchKind, MatchKind.exact);
    } finally {
      await db.close();
    }
  });
}
