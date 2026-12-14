import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:test/test.dart';

final de = LanguageCode('de');
final src = StableId('src');

Lexeme lex(String id, String lemma, String pos) => Lexeme(
    id: StableId(id),
    lemma: lemma,
    languageCode: de,
    partOfSpeech: pos,
    sourceRecordId: src);

WordSense sense(String id, String lexId, String def) => WordSense(
    id: StableId(id),
    lexemeId: StableId(lexId),
    definitionText: def,
    definitionLanguageCode: LanguageCode('en'),
    senseOrder: 0,
    sourceRecordId: src);

class FakeLexemes implements LexemeRepository {
  FakeLexemes(this.lexemes, this.forms);
  final List<Lexeme> lexemes;
  final Map<String, String> forms; // form text -> lexeme id

  @override
  Future<List<Lexeme>> findByLemma(String lemma,
          {LanguageCode? languageCode}) async =>
      [for (final l in lexemes) if (l.lemma == lemma) l];

  @override
  Future<List<Lexeme>> findByForm(String formText,
          {LanguageCode? languageCode}) async =>
      [for (final l in lexemes) if (forms[formText] == l.id.value) l];

  @override
  Future<Lexeme?> getById(StableId id) async => null;
  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async => [];
  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) async => null;
}

class FakeSenses implements WordSenseRepository {
  FakeSenses(this.all);
  final List<WordSense> all;

  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async =>
      [for (final s in all) if (s.lexemeId == lexemeId) s];
  @override
  Future<WordSense?> getById(StableId id) async => null;
}

void main() {
  const words = {
    'Haus', 'Tür', 'Arbeit', 'Zimmer', 'Straße', 'Bahn', 'Straßenbahn',
    'Haltestelle', 'Halt', 'Stelle', 'rufen', 'anrufen', 'an',
  };
  bool isWord(String w) => words.contains(w);

  group('CompoundSplitter', () {
    final splitter = CompoundSplitter(isWord: isWord);

    test('a noun part after the first is capitalized', () {
      expect(splitter.split('Haustür'), CompoundSplit(['Haus', 'Tür'], ['']));
    });

    test('linking elements are kept', () {
      expect(splitter.split('Arbeitszimmer'),
          CompoundSplit(['Arbeit', 'Zimmer'], ['s']));
    });

    test('the fewest parts win', () {
      expect(splitter.split('Straßenbahnhaltestelle'),
          CompoundSplit(['Straßenbahn', 'Haltestelle'], ['']));
    });

    test('a Word is never split, nor is an unknown word', () {
      expect(splitter.split('Straßenbahn'), isNull);
      expect(splitter.split('Haltestelle'), isNull);
      expect(splitter.split('Hausboot'), isNull);
      expect(splitter.split('Haus-Tür'), isNull);
    });
  });

  group('resolveSeparableVerb', () {
    Set<String> lemmas(String w) => w == 'rufe' ? {'rufen'} : const {};
    List<String> resolve(List<String> tokens, int index,
            [Set<int> breaks = const {}]) =>
        resolveSeparableVerb(
            tokens: tokens,
            breaks: breaks,
            index: index,
            verbLemmas: lemmas,
            isWord: isWord);

    test('the verb and the particle both resolve', () {
      final t = ['Ich', 'rufe', 'dich', 'morgen', 'an'];
      expect(resolve(t, 1), ['anrufen']);
      expect(resolve(t, 4), ['anrufen']);
      expect(resolve(t, 2), isEmpty);
    });

    test('a particle in another clause does not', () {
      final t = ['Ich', 'rufe', 'dich', 'und', 'er', 'kommt', 'an'];
      expect(resolve(t, 1), isEmpty);
      expect(resolve(['Ich', 'rufe', 'dich', 'er', 'an'], 1, {2}), isEmpty);
    });

    test('a particle not at the clause end is a preposition', () {
      expect(resolve(['Ich', 'rufe', 'an', 'dich'], 2), isEmpty);
    });
  });

  group('DefaultLookupEngine for German', () {
    final lexemes = [
      lex('rufen', 'rufen', 'verb'),
      lex('anrufen', 'anrufen', 'verb'),
      lex('an', 'an', 'prep'),
      lex('Haus', 'Haus', 'noun'),
      lex('Tür', 'Tür', 'noun'),
    ];
    final senses = [
      sense('s1', 'rufen', 'to call'),
      sense('s2', 'anrufen', 'to phone'),
      sense('s3', 'an', 'at'),
      sense('s4', 'Haus', 'house'),
      sense('s5', 'Tür', 'door'),
    ];
    final strategies = LanguageStrategyRegistry();
    registerBuiltInStrategies(strategies);
    final engine = DefaultLookupEngine(
      strategies: strategies,
      lexemes: FakeLexemes(lexemes, {'rufe': 'rufen'}),
      senses: FakeSenses(senses),
      compoundSupport: {'de': CompoundLookupSupport(isWord: isWord)},
    );

    Future<LookupResult> look(String text, String word) {
      final start = text.lastIndexOf(word);
      final token = Token(
          text: word, start: start, end: start + word.length, language: de);
      final ctx = LookupContext(
          token: token,
          surroundingText: text,
          sourceLanguage: de,
          kind: LookupContextKind.example);
      return engine.lookupToken(token, text, de, ctx);
    }

    test('the separable verb comes before the stem', () async {
      final r = await look('Ich rufe dich an.', 'rufe');
      expect([for (final c in r.candidates) c.lexeme.lemma],
          ['anrufen', 'rufen']);
      expect([for (final c in r.candidates) c.matchKind],
          [LookupMatchKind.separableVerb, LookupMatchKind.inflectedForm]);
      expect(r.compound, isNull);
    });

    test('the particle resolves to the separable verb first', () async {
      final r = await look('Ich rufe dich an.', 'an');
      expect([for (final c in r.candidates) c.lexeme.lemma],
          ['anrufen', 'an']);
    });

    test('an unknown compound returns its parts in order', () async {
      final r = await look('Die Haustür ist offen.', 'Haustür');
      expect([for (final c in r.candidates) c.lexeme.lemma], ['Haus', 'Tür']);
      expect(r.candidates.every((c) => c.matchKind == LookupMatchKind.compoundPart),
          isTrue);
      expect(r.compound, CompoundSplit(['Haus', 'Tür'], ['']));
    });

    test('a word with its own entry is not split', () async {
      final r = await look('Das Haus ist alt.', 'Haus');
      expect(r.candidates.single.matchKind, LookupMatchKind.exactLemma);
      expect(r.compound, isNull);
    });

    test('German function words do not pick the sense', () async {
      WordSense deSense(String id, String def, int order) => WordSense(
          id: StableId(id),
          lexemeId: StableId('Haus2'),
          definitionText: def,
          definitionLanguageCode: de,
          senseOrder: order,
          sourceRecordId: src);
      final e = DefaultLookupEngine(
        strategies: strategies,
        lexemes: FakeLexemes([lex('Haus2', 'Haus', 'noun')], {}),
        senses: FakeSenses([
          deSense('d1', 'zum Wohnen dienendes Gebäude', 0),
          deSense('d2',
              'einer der zwölf Abschnitte, in die der Tierkreis eingeteilt ist',
              1),
        ]),
      );
      const text = 'Das Haus ist alt.';
      final token = Token(text: 'Haus', start: 4, end: 8, language: de);
      final r = await e.lookupToken(
          token,
          text,
          de,
          LookupContext(
              token: token,
              surroundingText: text,
              sourceLanguage: de,
              kind: LookupContextKind.example));
      expect(r.candidates.single.senses.first.id.value, 'd1');
      expect(r.candidates.single.relevance, 0);
    });

    test('a language without support is unchanged', () async {
      final en = LanguageCode('en');
      const text = 'Haustür';
      final token = Token(text: text, start: 0, end: 7, language: en);
      final r = await engine.lookupToken(
          token,
          text,
          en,
          LookupContext(
              token: token,
              surroundingText: text,
              sourceLanguage: en,
              kind: LookupContextKind.example));
      expect(r.isNotFound, isTrue);
    });
  });
}
