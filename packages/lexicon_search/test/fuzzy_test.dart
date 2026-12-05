import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  group('boundedDamerauLevenshtein', () {
    test('basic distances', () {
      expect(boundedDamerauLevenshtein('run', 'run'), 0);
      expect(boundedDamerauLevenshtein('run', 'ran'), 1);
      expect(boundedDamerauLevenshtein('run', 'runs'), 1);
      expect(boundedDamerauLevenshtein('run', 'un'), 1);
      expect(boundedDamerauLevenshtein('', 'ab'), 2);
      expect(boundedDamerauLevenshtein('', ''), 0);
    });

    test('adjacent transposition costs 1', () {
      expect(boundedDamerauLevenshtein('form', 'from'), 1);
      expect(boundedDamerauLevenshtein('ca', 'abc', maxDistance: 5), 2);
    });

    test('caps at maxDistance + 1', () {
      expect(boundedDamerauLevenshtein('kitten', 'sitting'), 3);
      expect(boundedDamerauLevenshtein('kitten', 'sitting', maxDistance: 5), 3);
      expect(boundedDamerauLevenshtein('abc', 'xyzxyz'), 3);
      expect(boundedDamerauLevenshtein('abc', 'xyz', maxDistance: 0), 1);
    });

    test('works on code points and rejects negative bounds', () {
      expect(boundedDamerauLevenshtein('mèo', 'meo'), 1);
      expect(boundedDamerauLevenshtein('a😀', 'a'), 1);
      expect(() => boundedDamerauLevenshtein('a', 'b', maxDistance: -1),
          throwsArgumentError);
    });
  });

  group('fuzzy suggestions', () {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    late KnowledgeDatabase db;
    late SearchEngine engine;

    setUp(() async {
      db = await buildFixtureDatabase();
      engine = KnowledgeSearchEngine(db);
      addTearDown(db.close);
    });

    test('misspelling returns suggestion within distance 2', () async {
      final r = await engine.search('rnu');
      final hit = r.firstWhere((x) => x.matchKind == MatchKind.fuzzy);
      expect(hit.headword, 'run');
      expect(hit.stableId, StableId('lex-run'));
      expect(hit.matchedField, MatchedField.headword);
      expect(hit.score, lessThan(2));
      expect(
          r.where((x) => x.matchKind == MatchKind.fuzzy).every((x) => x.score < 3),
          isTrue);
    });

    test('no suggestions when a headword matches exactly', () async {
      expect((await engine.search('run')).map((x) => x.matchKind),
          isNot(contains(MatchKind.fuzzy)));
      // Folded-exact also counts as an exact headword match.
      expect((await engine.search('meo')).map((x) => x.matchKind),
          isNot(contains(MatchKind.fuzzy)));
    });

    test('suggestions beyond distance 2 are excluded', () async {
      final r = await engine.search('rxxxn');
      expect(r.where((x) => x.matchKind == MatchKind.fuzzy), isEmpty);
    });

    test('closer suggestions rank first', () async {
      final r = await engine.search('runnr');
      final fuzzy = r.where((x) => x.matchKind == MatchKind.fuzzy).toList();
      expect(fuzzy.first.headword, 'runner');
      expect(fuzzy.first.score, lessThan(2));
    });

    test('exact diacritic match ranks above folded-only match', () async {
      await db.customStatement(
          "INSERT INTO lexeme VALUES ('lex-meu','meu','meu','vi','noun','src'),"
          "('lex-mew','mếu','meu','vi','noun','src')");
      await db.customStatement(
          "INSERT INTO lemma_trigram VALUES ('lex-meu','meu'),('lex-mew','mếu')");
      // 'meu' is folded-equal to 'mếu', so it is exact-folded, not fuzzy.
      final r = await engine.search('mếu');
      expect(r.first.headword, 'mếu');
      expect(r.first.matchKind, MatchKind.exact);
    });

    test('short queries use the length-based fallback and honor filters',
        () async {
      final r = await engine.search('ru');
      expect(r.any((x) => x.headword == 'run'), isTrue);
      final vi = await engine.search('rnu', sourceLanguage: LanguageCode('vi'));
      expect(vi.where((x) => x.matchKind == MatchKind.fuzzy), isEmpty);
    });
  });
}
