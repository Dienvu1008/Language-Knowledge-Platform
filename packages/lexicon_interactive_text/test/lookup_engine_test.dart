import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:test/test.dart';

final en = LanguageCode('en');
final src = StableId('src');

Lexeme lex(String id, String lemma) => Lexeme(
    id: StableId(id),
    lemma: lemma,
    languageCode: en,
    partOfSpeech: 'x',
    sourceRecordId: src);

WordSense sense(String id, String lexId, String def, int order) => WordSense(
    id: StableId(id),
    lexemeId: StableId(lexId),
    definitionText: def,
    definitionLanguageCode: en,
    senseOrder: order,
    sourceRecordId: src);

class FakeLexemes implements LexemeRepository {
  FakeLexemes(this.lexemes, this.forms);
  final List<Lexeme> lexemes;
  final Map<String, String> forms; // form text -> lexeme id

  @override
  Future<List<Lexeme>> findByLemma(String lemma, {LanguageCode? languageCode}) async =>
      [for (final l in lexemes) if (l.lemma == lemma) l];

  @override
  Future<List<Lexeme>> findByForm(String formText, {LanguageCode? languageCode}) async =>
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
  final lexemes = [
    lex('bank-fin', 'bank'),
    lex('bank-river', 'bank'),
    lex('run', 'run'),
    lex('look-up', 'look up'),
    lex('look', 'look'),
  ];
  final senses = [
    sense('s1', 'bank-fin', 'an institution that holds money', 0),
    sense('s2', 'bank-river', 'the land beside a river', 0),
    sense('s3', 'run', 'to move fast', 0),
    sense('s4', 'look-up', 'to search for information', 0),
    sense('s5', 'look', 'to direct your eyes', 0),
  ];
  final strategies = LanguageStrategyRegistry();
  registerBuiltInStrategies(strategies, englishLookup: multiwordLookupFromSet({'look up'}));
  final engine = DefaultLookupEngine(
    strategies: strategies,
    lexemes: FakeLexemes(lexemes, {'ran': 'run', 'running': 'run'}),
    senses: FakeSenses(senses),
  );

  Future<LookupResult> look(String text, String word, LookupContextKind kind) {
    final start = text.indexOf(word);
    final token = Token(text: word, start: start, end: start + word.length, language: en);
    final ctx = LookupContext(
        token: token, surroundingText: text, sourceLanguage: en, kind: kind);
    return engine.lookupToken(token, text, en, ctx).then((r) {
      expect(r.context, same(ctx));
      return r;
    });
  }

  test('tokenize uses the registered strategy', () {
    expect([for (final t in engine.tokenize('look up the run', en)) t.text],
        ['look up', 'the', 'run']);
  });

  test('exact lemma resolves, single match is not ambiguous', () async {
    final r = await look('I run daily', 'run', LookupContextKind.example);
    expect(r.candidates.single.matchKind, LookupMatchKind.exactLemma);
    expect(r.isAmbiguous, isFalse);
  });

  test('inflected form resolves to lemma', () async {
    final r = await look('He ran home', 'ran', LookupContextKind.definition);
    expect(r.candidates.single.lexeme.lemma, 'run');
    expect(r.candidates.single.matchKind, LookupMatchKind.inflectedForm);
  });

  test('multiword entry precedes single-word entry', () async {
    final r = await look('Please look up the word', 'look', LookupContextKind.usageNote);
    expect(r.candidates.map((c) => c.lexeme.lemma), ['look up', 'look']);
    expect(r.candidates.first.matchKind, LookupMatchKind.multiword);
    expect(r.isAmbiguous, isTrue);
  });

  test('ambiguous candidates are ordered by context relevance', () async {
    final river = await look('We sat on the bank of the river', 'bank',
        LookupContextKind.translation);
    expect(river.isAmbiguous, isTrue);
    expect(river.candidates.first.lexeme.id.value, 'bank-river');
    final money = await look('She keeps money in the bank', 'bank',
        LookupContextKind.relationDescription);
    expect(money.candidates.first.lexeme.id.value, 'bank-fin');
  });

  test('not found carries token and context for every context kind', () async {
    for (final kind in LookupContextKind.values) {
      final r = await look('a zzyzx here', 'zzyzx', kind);
      expect(r.isNotFound, isTrue);
      expect(r.token.text, 'zzyzx');
      expect(r.context.kind, kind);
    }
  });
}
