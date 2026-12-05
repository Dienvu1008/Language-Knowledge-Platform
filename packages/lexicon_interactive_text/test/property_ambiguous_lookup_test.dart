import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';

final en = LanguageCode('en');
final src = StableId('src');

const markers = ['alpha', 'bravo', 'delta', 'echo', 'gamma', 'sigma'];

class FakeLexemes implements LexemeRepository {
  FakeLexemes(this.lexemes);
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
  final strategies = LanguageStrategyRegistry();
  registerBuiltInStrategies(strategies,
      englishLookup: multiwordLookupFromSet(const {}));

  // Feature: language-knowledge-platform, Property 20: Ambiguous lookups are flagged and ordered
  // **Validates: Requirements 6.5**
  Glados3(
    any.intInRange(2, markers.length + 1), // number of homographs
    any.intInRange(0, 1000), // which homograph the context favours
    any.intInRange(0, LookupContextKind.values.length),
    ExploreConfig(numRuns: 100),
  ).test(
    'a token matching several lexemes returns all, flagged ambiguous, '
    'ordered by context relevance',
    (count, pick, kindIndex) async {
      final chosen = pick % count;
      final lexemes = [
        for (var i = 0; i < count; i++)
          Lexeme(
              id: StableId('bank-$i'),
              lemma: 'bank',
              languageCode: en,
              partOfSpeech: 'noun',
              sourceRecordId: src),
      ];
      final senses = [
        for (var i = 0; i < count; i++)
          WordSense(
              id: StableId('sense-$i'),
              lexemeId: StableId('bank-$i'),
              definitionText: 'sense of ${markers[i]}',
              definitionLanguageCode: en,
              senseOrder: 0,
              sourceRecordId: src),
      ];
      final engine = DefaultLookupEngine(
        strategies: strategies,
        lexemes: FakeLexemes(lexemes),
        senses: FakeSenses(senses),
      );

      final text = 'the bank near ${markers[chosen]}';
      final start = text.indexOf('bank');
      final token =
          Token(text: 'bank', start: start, end: start + 4, language: en);
      final ctx = LookupContext(
        token: token,
        surroundingText: text,
        sourceLanguage: en,
        kind: LookupContextKind.values[kindIndex],
      );

      final result = await engine.lookupToken(token, text, en, ctx);

      expect(result.isAmbiguous, isTrue);
      expect({for (final c in result.candidates) c.lexeme.id.value},
          {for (final l in lexemes) l.id.value});
      expect(result.candidates, hasLength(count));
      expect(result.candidates.first.lexeme.id.value, 'bank-$chosen');
      for (var i = 1; i < result.candidates.length; i++) {
        expect(result.candidates[i - 1].relevance,
            greaterThanOrEqualTo(result.candidates[i].relevance));
      }
      expect(result.context, same(ctx));
    },
  );
}
