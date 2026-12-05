import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';

final _en = LanguageCode('en');
final _src = StableId('src');

Lexeme _lex(String id, String lemma) => Lexeme(
    id: StableId(id),
    lemma: lemma,
    languageCode: _en,
    partOfSpeech: 'x',
    sourceRecordId: _src);

WordSense _sense(String id, String lexId, String def) => WordSense(
    id: StableId(id),
    lexemeId: StableId(lexId),
    definitionText: def,
    definitionLanguageCode: _en,
    senseOrder: 0,
    sourceRecordId: _src);

class _FakeLexemes implements LexemeRepository {
  _FakeLexemes(this.lexemes, this.forms);
  final List<Lexeme> lexemes;
  final Map<String, String> forms;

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

class _FakeSenses implements WordSenseRepository {
  _FakeSenses(this.all);
  final List<WordSense> all;

  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async =>
      [for (final s in all) if (s.lexemeId == lexemeId) s];
  @override
  Future<WordSense?> getById(StableId id) async => null;
}

// Words covering exact lemma, ambiguous, inflected, multiword, and not-found.
const _words = ['run', 'bank', 'ran', 'look', 'zzyzx', 'qwerty'];

void main() {
  final strategies = LanguageStrategyRegistry();
  registerBuiltInStrategies(strategies,
      englishLookup: multiwordLookupFromSet({'look up'}));
  final engine = DefaultLookupEngine(
    strategies: strategies,
    lexemes: _FakeLexemes([
      _lex('bank-fin', 'bank'),
      _lex('bank-river', 'bank'),
      _lex('run', 'run'),
      _lex('look-up', 'look up'),
      _lex('look', 'look'),
    ], {
      'ran': 'run'
    }),
    senses: _FakeSenses([
      _sense('s1', 'bank-fin', 'an institution that holds money'),
      _sense('s2', 'bank-river', 'the land beside a river'),
      _sense('s3', 'run', 'to move fast'),
      _sense('s4', 'look-up', 'to search for information'),
      _sense('s5', 'look', 'to direct your eyes'),
    ]),
  );

  // Feature: language-knowledge-platform, Property 22: Lookup_Context is preserved
  // **Validates: Requirements 6.7**
  Glados3<int, int, int>(
    any.intInRange(0, _words.length),
    any.intInRange(0, LookupContextKind.values.length),
    any.intInRange(0, 4),
    ExploreConfig(numRuns: 200),
  ).test('lookup result carries the supplied Lookup_Context unchanged',
      (wordIdx, kindIdx, padIdx) async {
    final word = _words[wordIdx];
    final kind = LookupContextKind.values[kindIdx];
    final text = '${'ab ' * padIdx}$word${' cd' * padIdx}';
    final start = text.indexOf(word);
    final token =
        Token(text: word, start: start, end: start + word.length, language: _en);
    final ctx = LookupContext(
        token: token, surroundingText: text, sourceLanguage: _en, kind: kind);

    final result = await engine.lookupToken(token, text, _en, ctx);

    expect(result.context, same(ctx));
    expect(result.context.kind, kind);
    expect(result.context.surroundingText, text);
    expect(result.context.token, token);
    expect(result.context.sourceLanguage, _en);
  });

  test('all five context kinds are exercised', () {
    expect(LookupContextKind.values.length, 5);
  });
}
