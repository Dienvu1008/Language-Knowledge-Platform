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
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async => [];
  @override
  Future<WordSense?> getById(StableId id) async => null;
}

void main() {
  final strategies = LanguageStrategyRegistry();
  registerBuiltInStrategies(strategies,
      englishLookup: multiwordLookupFromSet({'look up'}));
  // Lexicon contains only words without the letter 'z', so any token that
  // starts with "zz" matches no Lexeme.
  final engine = DefaultLookupEngine(
    strategies: strategies,
    lexemes: _FakeLexemes([
      _lex('run', 'run'),
      _lex('bank', 'bank'),
      _lex('look-up', 'look up'),
      _lex('look', 'look'),
    ], {
      'ran': 'run'
    }),
    senses: _FakeSenses(),
  );

  // Feature: language-knowledge-platform, Property 23: Not-found result shape
  // **Validates: Requirements 6.9**
  Glados3<String, int, int>(
    any.lowercaseLetters,
    any.intInRange(0, LookupContextKind.values.length),
    any.intInRange(0, 4),
    ExploreConfig(numRuns: 200),
  ).test('unmatched token yields not-found with exactly that token and context',
      (suffix, kindIdx, padIdx) async {
    final word = 'zz$suffix';
    final kind = LookupContextKind.values[kindIdx];
    final text = '${'ab ' * padIdx}$word${' cd' * padIdx}';
    final start = text.indexOf(word);
    final token =
        Token(text: word, start: start, end: start + word.length, language: _en);
    final ctx = LookupContext(
        token: token, surroundingText: text, sourceLanguage: _en, kind: kind);

    final result = await engine.lookupToken(token, text, _en, ctx);

    expect(result.isNotFound, isTrue);
    expect(result.candidates, isEmpty);
    expect(result.isAmbiguous, isFalse);
    expect(result.token, token);
    expect(result.context, same(ctx));
    expect(result.context.token, token);
    expect(result.context.kind, kind);
  });
}
