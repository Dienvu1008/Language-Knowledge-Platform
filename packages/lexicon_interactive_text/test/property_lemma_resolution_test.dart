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
  _Lexemes(this.lexemes, this.forms);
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

class _Senses implements WordSenseRepository {
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async => [];
  @override
  Future<WordSense?> getById(StableId id) async => null;
}

void main() {
  // Feature: language-knowledge-platform, Property 21: Inflected forms resolve to their lemma
  // **Validates: Requirements 6.6**
  Glados2<String, String>(any.lowercaseLetters, any.lowercaseLetters,
      ExploreConfig(numRuns: 120))
      .test('inflected form token resolves to the lexeme owning its lemma',
          (lemmaTail, formTail) async {
    // Distinct prefixes guarantee the form text never equals any lemma.
    final lemma = 'l$lemmaTail';
    final form = 'f$formTail';
    final owner = _lex('owner', lemma);
    final other = _lex('other', 'zother');

    final strategies = LanguageStrategyRegistry();
    registerBuiltInStrategies(strategies);
    final engine = DefaultLookupEngine(
      strategies: strategies,
      lexemes: _Lexemes([owner, other], {form: 'owner'}),
      senses: _Senses(),
    );

    final text = 'x $form y';
    final start = text.indexOf(form);
    final token =
        Token(text: form, start: start, end: start + form.length, language: _en);
    final ctx = LookupContext(
        token: token,
        surroundingText: text,
        sourceLanguage: _en,
        kind: LookupContextKind.example);

    final r = await engine.lookupToken(token, text, _en, ctx);
    expect(r.isNotFound, isFalse);
    expect(r.candidates.single.lexeme.id, owner.id);
    expect(r.candidates.single.lexeme.lemma, lemma);
    expect(r.candidates.single.matchKind, LookupMatchKind.inflectedForm);
  });
}
