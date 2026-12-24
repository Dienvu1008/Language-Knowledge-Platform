// Search by inflected and alternative forms (MatchedField.form, 0.10.0).
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';
import 'package:test/test.dart';

import 'fixture.dart';

Future<KnowledgeDatabase> _withForms() async {
  final db = await buildFixtureDatabase();
  for (final s in const [
    "INSERT INTO language VALUES ('de','German')",
    "INSERT INTO lexeme VALUES ('lex-haus','Haus','haus','de','noun','src')",
    "INSERT INTO word_sense VALUES ('s-haus','lex-haus','Gebäude','de',0,'src')",
    'INSERT INTO lexeme_form VALUES '
        "('f-ran','lex-run','ran','inflection'),"
        "('f-run','lex-run','run','lemma'),"
        "('f-runs','lex-run','runs','inflection'),"
        "('f-runners','lex-runner','runners','plural'),"
        "('f-haeuser','lex-haus','Häuser','plural'),"
        // Vietnamese packs store combining words as inflections.
        "('f-cai','lex-meo','con','inflection'),"
        "('f-meo2','lex-meo','mieo','alternativeSpelling')",
  ]) {
    await db.customStatement(s);
  }
  return db;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KnowledgeDatabase db;
  late SearchEngine engine;

  setUp(() async {
    db = await _withForms();
    engine = KnowledgeSearchEngine(db);
    addTearDown(db.close);
  });

  test('an inflected form finds its lexeme first', () async {
    final r = await engine.search('ran');
    expect(r.first.headword, 'run');
    expect(r.first.matchedField, MatchedField.form);
    expect(r.first.matchKind, MatchKind.exact);
    expect(r.first.gloss, 'to move fast on foot');
  });

  test('a form ranks after an exact headword and before prefixes', () async {
    final r = await engine.search('runners');
    expect(r.first.headword, 'runner');
    expect(r.first.matchedField, MatchedField.form);
  });

  test('the lemma itself is a headword match only', () async {
    final r = await engine.search('run');
    expect(r.first.matchedField, MatchedField.headword);
    expect(r.where((x) => x.matchedField == MatchedField.form), isEmpty);
  });

  test('a lower-case query finds a capitalized form', () async {
    final r = await engine.search('häuser');
    expect(r.first.headword, 'Haus');
    expect(r.first.matchedField, MatchedField.form);
  });

  test('the source language filter applies to forms', () async {
    final r = await engine.search('ran', sourceLanguage: LanguageCode('vi'));
    expect(r.where((x) => x.matchedField == MatchedField.form), isEmpty);
    expect(
      (await engine.search('ran', sourceLanguage: LanguageCode('en'))).first.headword,
      'run',
    );
  });

  test('a form match still allows spelling suggestions', () async {
    // "runs" is a form of run and no headword: suggestions are still made
    // (Requirement 5.3), ranked after the form.
    final r = await engine.search('runs');
    expect(r.first.headword, 'run');
    expect(r.first.matchedField, MatchedField.form);
    expect(r.skip(1).map((x) => x.matchKind), contains(MatchKind.fuzzy));
  });

  test('Vietnamese matches alternative spellings, not inflections', () async {
    expect(
      (await engine.search('con')).where((x) => x.matchedField == MatchedField.form),
      isEmpty,
    );
    final r = await engine.search('mieo');
    expect(r.first.headword, 'mèo');
    expect(r.first.matchedField, MatchedField.form);
  });

  test('multi-pack search keeps form matches', () async {
    final other = await buildFixtureDatabase();
    addTearDown(other.close);
    final multi = MultiPackSearchEngine(
        [KnowledgeSearchEngine(other), KnowledgeSearchEngine(db)]);
    final r = await multi.search('ran');
    expect(r.first.headword, 'run');
    expect(r.first.matchedField, MatchedField.form);
  });
}
