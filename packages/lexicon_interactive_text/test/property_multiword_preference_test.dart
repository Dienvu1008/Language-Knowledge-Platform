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

class _Lexemes implements LexemeRepository {
  _Lexemes(this.lexemes);
  final List<Lexeme> lexemes;

  @override
  Future<List<Lexeme>> findByLemma(String lemma,
          {LanguageCode? languageCode}) async =>
      [for (final l in lexemes) if (l.lemma == lemma) l];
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

class _Senses implements WordSenseRepository {
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async => [];
  @override
  Future<WordSense?> getById(StableId id) async => null;
}

void main() {
  // Feature: language-knowledge-platform, Property 19: Multiword preference
  // **Validates: Requirements 6.4**
  Glados2<String, String>(any.lowercaseLetters, any.lowercaseLetters,
      ExploreConfig(numRuns: 120))
      .test('multiword entry is ranked ahead of the single-word entry',
          (a, b) async {
    // Prefixes keep both words non-empty and make the neighbours distinct.
    final first = 'a$a';
    final second = 'b$b';
    final phrase = '$first $second';

    final single = _lex('single', first);
    final multi = _lex('multi', phrase);

    final strategies = LanguageStrategyRegistry();
    registerBuiltInStrategies(strategies,
        englishLookup: multiwordLookupFromSet({phrase}));
    final engine = DefaultLookupEngine(
      strategies: strategies,
      // Single-word entry listed first so ordering cannot be accidental.
      lexemes: _Lexemes([single, multi]),
      senses: _Senses(),
    );

    final text = 'x $phrase y';
    final start = text.indexOf(first);

    // The tapped token is the single word at the multiword's position.
    final token = Token(
        text: first, start: start, end: start + first.length, language: _en);
    final ctx = LookupContext(
        token: token,
        surroundingText: text,
        sourceLanguage: _en,
        kind: LookupContextKind.example);

    final r = await engine.lookupToken(token, text, _en, ctx);
    final ids = [for (final c in r.candidates) c.lexeme.id];
    expect(ids, contains(multi.id));
    expect(ids, contains(single.id));
    expect(ids.indexOf(multi.id), lessThan(ids.indexOf(single.id)));
    expect(r.candidates.first.lexeme.id, multi.id);
    expect(r.candidates.first.matchKind, LookupMatchKind.multiword);
  });
}
