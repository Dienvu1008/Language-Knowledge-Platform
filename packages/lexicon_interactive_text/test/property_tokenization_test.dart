import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';

final _en = LanguageCode('en');
final _vi = LanguageCode('vi');

class _NoLexemes implements LexemeRepository {
  @override
  Future<List<Lexeme>> findByLemma(String lemma,
          {LanguageCode? languageCode}) async =>
      [];
  @override
  Future<List<Lexeme>> findByForm(String formText,
          {LanguageCode? languageCode}) async =>
      [];
  @override
  Future<Lexeme?> getById(StableId id) async => null;
  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async => [];
  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) async => null;
}

class _NoSenses implements WordSenseRepository {
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async => [];
  @override
  Future<WordSense?> getById(StableId id) async => null;
}

DefaultLookupEngine _engine({Set<String> en = const {}, Set<String> vi = const {}}) {
  final strategies = LanguageStrategyRegistry();
  registerBuiltInStrategies(
    strategies,
    englishLookup: multiwordLookupFromSet(en),
    vietnameseLookup: multiwordLookupFromSet(vi),
  );
  return DefaultLookupEngine(
    strategies: strategies,
    lexemes: _NoLexemes(),
    senses: _NoSenses(),
  );
}

void _expectValidOffsets(String text, List<Token> tokens, LanguageCode lang) {
  var previousEnd = 0;
  for (final t in tokens) {
    expect(t.text, isNotEmpty);
    expect(t.start, greaterThanOrEqualTo(previousEnd));
    expect(t.end, greaterThan(t.start));
    expect(t.end, lessThanOrEqualTo(text.length));
    expect(text.substring(t.start, t.end), t.text);
    expect(t.language, lang);
    previousEnd = t.end;
  }
}

void main() {
  // Feature: language-knowledge-platform, Property 18: Tokenization never uses naive splitting
  // **Validates: Requirements 6.1, 6.2**
  Glados3<String, String, String>(
          any.nonEmptyLowercaseLetters, any.nonEmptyLowercaseLetters,
          any.nonEmptyLowercaseLetters, ExploreConfig(numRuns: 150))
      .test('English multiword spans stay single tokens with valid offsets',
          (a, b, c) {
    final expression = 'a$a b$b';
    final text = 'x$c $expression y$c';
    final engine = _engine(en: {expression});

    final tokens = engine.tokenize(text, _en);

    _expectValidOffsets(text, tokens, _en);
    final start = text.indexOf(expression);
    expect(
      tokens,
      contains(Token(
          text: expression,
          start: start,
          end: start + expression.length,
          language: _en)),
    );
    // A whitespace split would produce 4 pieces; the strategy yields 3.
    expect(tokens.length, text.split(' ').length - 1);
  });

  Glados3<String, String, String>(
          any.nonEmptyLowercaseLetters, any.nonEmptyLowercaseLetters,
          any.nonEmptyLowercaseLetters, ExploreConfig(numRuns: 150))
      .test('Vietnamese multi-syllable headwords stay single tokens',
          (a, b, c) {
    final expression = 'a$a b$b';
    final text = 'x$c $expression y$c';
    final engine = _engine(vi: {expression});

    final tokens = engine.tokenize(text, _vi);

    _expectValidOffsets(text, tokens, _vi);
    final start = text.indexOf(expression);
    expect(tokens.map((t) => t.text), contains(expression));
    expect(tokens.any((t) => t.start == start && t.end == start + expression.length),
        isTrue);
  });

  Glados2<List<String>, String>(
          any.list(any.nonEmptyLowercaseLetters), any.lowercaseLetters,
          ExploreConfig(numRuns: 150))
      .test('arbitrary text yields contiguous non-empty substring tokens',
          (words, noise) {
    final text = words.join(' $noise, ');
    for (final lang in [_en, _vi]) {
      final tokens = _engine().tokenize(text, lang);
      _expectValidOffsets(text, tokens, lang);
    }
  });
}
