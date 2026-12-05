// Search unit tests (Task 8.9) covering gaps left by search_engine_test.dart
// and fuzzy_test.dart. Requirements 18.4, 18.1, 5.10.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';
import 'package:test/test.dart';

import 'fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KnowledgeDatabase db;
  late SearchEngine engine;

  setUp(() async {
    db = await buildFixtureDatabase();
    engine = KnowledgeSearchEngine(db);
    addTearDown(db.close);
  });

  Iterable<SearchResult> byField(List<SearchResult> r, MatchedField f) =>
      r.where((x) => x.matchedField == f);

  group('exact and prefix', () {
    test('case-insensitive exact match', () async {
      final r = await engine.search('RUN');
      expect(r.first.headword, 'run');
      expect(r.first.matchKind, MatchKind.exact);
    });

    test('prefix query returns only longer headwords as prefix matches',
        () async {
      // 'run' also appears as a fuzzy suggestion (distance 1); exclude it.
      final r = byField(await engine.search('runn'), MatchedField.headword)
          .where((x) => x.matchKind != MatchKind.fuzzy)
          .toList();
      expect(r.map((x) => x.headword), ['runner']);
      expect(r.single.matchKind, MatchKind.prefix);
    });

    test('prefix matches carry the first sense as gloss', () async {
      final r = await engine.search('runn');
      expect(r.firstWhere((x) => x.headword == 'runner').gloss, 'one who runs');
    });

    test('unknown word returns no results', () async {
      expect(await engine.search('zzzzzzzz'), isEmpty);
    });
  });

  group('multiword', () {
    test('multiword prefix matches the whole expression', () async {
      final r = await engine.search('run a');
      final hit = r.firstWhere((x) => x.headword == 'run away');
      expect(hit.matchKind, MatchKind.prefix);
      expect(hit.matchedField, MatchedField.headword);
    });

    test('inner whitespace in the query is collapsed', () async {
      final r = await engine.search('  run \t  away ');
      expect(r.first.headword, 'run away');
      expect(r.first.matchKind, MatchKind.exact);
    });

    test('multiword definition query requires every word, in any order',
        () async {
      final r = await engine.search('sprint jog');
      final hit = byField(r, MatchedField.definition).single;
      expect(hit.stableId, StableId('s-run-2'));
      final none = await engine.search('jog flee');
      expect(byField(none, MatchedField.definition), isEmpty);
    });

    test('multiword definition phrase finds the sense', () async {
      final r = await engine.search('to flee');
      final hit = byField(r, MatchedField.definition).single;
      expect(hit.stableId, StableId('s-runaway'));
      expect(hit.lexemeId, StableId('lex-runaway'));
      expect(hit.headword, 'run away');
    });
  });

  group('diacritics', () {
    test('uppercase accented and decomposed queries match exactly', () async {
      expect((await engine.search('MÈO')).first.matchKind, MatchKind.exact);
      expect((await engine.search('me\u0300o')).first.matchKind,
          MatchKind.exact);
    });

    test('folded prefix is classified by whether diacritics match', () async {
      final folded = await engine.search('me');
      expect(folded.first.headword, 'mèo');
      expect(folded.first.matchKind, MatchKind.prefixFolded);
      final accented = await engine.search('mè');
      expect(accented.first.matchKind, MatchKind.prefix);
    });

    test('unaccented translation query is a folded text match', () async {
      final r = await engine.search('chay');
      final hits = byField(r, MatchedField.translation).toList();
      expect(hits, isNotEmpty);
      expect(hits.every((x) => x.matchKind == MatchKind.textFolded), isTrue);
      expect(hits.every((x) => x.stableId == StableId('lex-run')), isTrue);
    });

    test('accented translation query is an accent-preserving text match',
        () async {
      final r = await engine.search('chạy');
      final hits = byField(r, MatchedField.translation);
      expect(hits, isNotEmpty);
      expect(hits.every((x) => x.matchKind == MatchKind.text), isTrue);
    });

    test('autocomplete folds diacritics', () async {
      expect(await engine.autocomplete('me'), ['mèo']);
      expect(await engine.autocomplete('MEO'), ['mèo']);
    });
  });

  group('translation and definition', () {
    test('word-sense-level translation resolves to the owning lexeme',
        () async {
      final r = await engine.search('chạy');
      final hit = byField(r, MatchedField.translation).first;
      expect(hit.stableId, StableId('lex-run'));
      expect(hit.headword, 'run');
      expect(hit.entityType, SearchEntityType.lexeme);
      expect(hit.languageCode, LanguageCode('en'));
    });

    test('definition match reports the definition as gloss', () async {
      final r = await engine.search('flee');
      final hit = byField(r, MatchedField.definition).single;
      expect(hit.entityType, SearchEntityType.wordSense);
      expect(hit.matchKind, MatchKind.text);
      expect(hit.gloss, 'to flee');
    });
  });

  group('fuzzy', () {
    test('suggests a close headword differing by one diacritic-folded edit',
        () async {
      final r = await engine.search('meu');
      final hit = r.firstWhere((x) => x.matchKind == MatchKind.fuzzy);
      expect(hit.headword, 'mèo');
      expect(hit.stableId, StableId('lex-meo'));
    });

    test('suggests a headword for a missing letter', () async {
      final r = await engine.search('runer');
      final hit = r.firstWhere((x) => x.matchKind == MatchKind.fuzzy);
      expect(hit.headword, 'runner');
    });

    test('fuzzy results respect the source language filter', () async {
      final vi = await engine.search('meu', sourceLanguage: LanguageCode('vi'));
      expect(vi.any((x) => x.matchKind == MatchKind.fuzzy), isTrue);
      final en = await engine.search('meu', sourceLanguage: LanguageCode('en'));
      expect(en.where((x) => x.headword == 'mèo'), isEmpty);
    });
  });

  group('language filters', () {
    test('source filter applies to translation and definition matches',
        () async {
      final en = await engine.search('chạy', sourceLanguage: LanguageCode('en'));
      expect(byField(en, MatchedField.translation), isNotEmpty);
      final vi = await engine.search('chạy', sourceLanguage: LanguageCode('vi'));
      expect(vi, isEmpty);

      final cat = await engine.search('cat', sourceLanguage: LanguageCode('vi'));
      expect(byField(cat, MatchedField.definition).single.headword, 'mèo');
      final catEn =
          await engine.search('cat', sourceLanguage: LanguageCode('en'));
      expect(catEn, isEmpty);
    });

    test('target filter restricts translation matches by translation language',
        () async {
      final vi = await engine.search('chạy', targetLanguage: LanguageCode('vi'));
      expect(byField(vi, MatchedField.translation), isNotEmpty);
      final fr = await engine.search('chạy', targetLanguage: LanguageCode('fr'));
      expect(fr, isEmpty);
    });

    test('target filter keeps only entries with a translation into it',
        () async {
      final def =
          await engine.search('jog', targetLanguage: LanguageCode('vi'));
      expect(byField(def, MatchedField.definition).single.stableId,
          StableId('s-run-2'));
      // 'mèo' has no translations, so its definition is excluded.
      expect(await engine.search('cat', targetLanguage: LanguageCode('vi')),
          isEmpty);
    });

    test('source and target filters combine', () async {
      final r = await engine.search('run',
          sourceLanguage: LanguageCode('en'), targetLanguage: LanguageCode('vi'));
      expect(r.map((x) => x.headword).toSet(), {'run'});
      final none = await engine.search('run',
          sourceLanguage: LanguageCode('vi'), targetLanguage: LanguageCode('vi'));
      expect(none, isEmpty);
    });

    test('autocomplete honors the source language filter', () async {
      expect(await engine.autocomplete('run', sourceLanguage: LanguageCode('en')),
          ['run', 'runner', 'run away']);
      expect(await engine.autocomplete('me', sourceLanguage: LanguageCode('vi')),
          ['mèo']);
      expect(await engine.autocomplete('me', sourceLanguage: LanguageCode('en')),
          isEmpty);
    });
  });

  group('limit', () {
    test('search never returns more than limit results', () async {
      expect(await engine.search('run', limit: 2), hasLength(2));
      expect((await engine.search('run', limit: 2)).first.headword, 'run');
      expect(await engine.search('run', limit: 0), isEmpty);
    });

    test('autocomplete honors limit and shortest-first order', () async {
      expect(await engine.autocomplete('run', limit: 2), ['run', 'runner']);
      expect(await engine.autocomplete('run', limit: 0), isEmpty);
    });
  });
}
