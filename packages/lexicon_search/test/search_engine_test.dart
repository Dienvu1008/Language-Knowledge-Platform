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

  test('exact headword ranks first, prefix matches follow', () async {
    final r = await engine.search('run');
    expect(r.first.headword, 'run');
    expect(r.first.matchKind, MatchKind.exact);
    expect(r.first.matchedField, MatchedField.headword);
    expect(r.first.entityType, SearchEntityType.lexeme);
    expect(r.first.stableId, StableId('lex-run'));
    expect(r.first.languageCode, LanguageCode('en'));
    expect(r.first.gloss, 'to move fast on foot');
    expect(r.map((x) => x.headword), containsAll(['run away', 'runner']));
  });

  test('autocomplete returns prefix headwords, shortest first', () async {
    expect(await engine.autocomplete('run'), ['run', 'runner', 'run away']);
    expect(await engine.autocomplete('run', sourceLanguage: LanguageCode('vi')),
        isEmpty);
  });

  test('multiword expression is a single entry', () async {
    final r = await engine.search('run away');
    expect(r.first.headword, 'run away');
    expect(r.first.matchKind, MatchKind.exact);
  });

  test('translation match returns the owning lexeme', () async {
    final r = await engine.search('chạy bộ');
    final hit = r.firstWhere((x) => x.matchedField == MatchedField.translation);
    expect(hit.stableId, StableId('lex-run'));
    expect(hit.gloss, 'chạy bộ');
  });

  test('definition match returns the word sense', () async {
    final r = await engine.search('jog');
    final hit = r.firstWhere((x) => x.matchedField == MatchedField.definition);
    expect(hit.entityType, SearchEntityType.wordSense);
    expect(hit.stableId, StableId('s-run-2'));
    expect(hit.lexemeId, StableId('lex-run'));
  });

  test('diacritic folding matches headwords and translations', () async {
    final head = await engine.search('meo');
    expect(head.any((x) => x.headword == 'mèo' && x.matchedField == MatchedField.headword),
        isTrue);
    final trans = await engine.search('chay bo');
    expect(trans.any((x) => x.stableId == StableId('lex-run')), isTrue);
    final exact = await engine.search('mèo');
    expect(exact.first.matchKind, MatchKind.exact);
    expect(head.first.matchKind, MatchKind.exactFolded);
  });

  test('language filters', () async {
    expect(
        (await engine.search('meo', sourceLanguage: LanguageCode('en')))
            .where((x) => x.headword == 'mèo'),
        isEmpty);
    final vi = await engine.search('meo', sourceLanguage: LanguageCode('vi'));
    expect(vi.single.languageCode, LanguageCode('vi'));
    // 'run' has a vi translation but no fr translation.
    expect(
        (await engine.search('run', targetLanguage: LanguageCode('vi')))
            .map((x) => x.headword),
        contains('run'));
    expect(
        (await engine.search('run', targetLanguage: LanguageCode('fr'))),
        isEmpty);
  });

  test('empty and whitespace queries return [] without touching the database',
      () async {
    final closed = KnowledgeDatabase.inMemory();
    await closed.close();
    final e = KnowledgeSearchEngine(closed);
    expect(await e.search(''), isEmpty);
    expect(await e.search('  \t\n '), isEmpty);
    expect(await e.autocomplete('   '), isEmpty);
  });

  test('query with no word characters does not fail', () async {
    expect(await engine.search('???'), isEmpty);
  });
}
