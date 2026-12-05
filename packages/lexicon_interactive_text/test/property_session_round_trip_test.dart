import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';

final _en = LanguageCode('en');
final _src = StableId('src');

LookupEntry _entry(String word, int candidateCount) {
  final token = Token(text: word, start: 0, end: word.length, language: _en);
  final ctx = LookupContext(
      token: token,
      surroundingText: 'about $word',
      sourceLanguage: _en,
      kind: LookupContextKind.definition);
  return LookupEntry(
    result: LookupResult(
      token: token,
      context: ctx,
      candidates: [
        for (var i = 0; i < candidateCount; i++)
          LookupCandidate(
            lexeme: Lexeme(
                id: StableId('$word-$i'),
                lemma: word,
                languageCode: _en,
                partOfSpeech: 'x',
                sourceRecordId: _src),
            senses: const [],
            matchKind: LookupMatchKind.exactLemma,
            relevance: 0,
          ),
      ],
      isAmbiguous: candidateCount > 1,
    ),
  );
}

void main() {
  // Feature: language-knowledge-platform, Property 24: Lookup session push/back is a round trip
  // **Validates: Requirements 7.9**
  Glados2(any.list(any.positiveIntOrZero), any.positiveIntOrZero,
          ExploreConfig(numRuns: 100))
      .test('N pushes followed by N backs return to the empty session',
          (seeds, _) {
    var session = LookupSession.empty();
    expect(session.isActive, isFalse);

    for (var i = 0; i < seeds.length; i++) {
      session = session.push(_entry('w${seeds[i] % 50}', seeds[i] % 4));
      expect(session.depth, i + 1);
      expect(session.isActive, isTrue);
    }
    for (var i = 0; i < seeds.length; i++) {
      session = session.back();
    }

    expect(session.isActive, isFalse);
    expect(session.depth, 0);
    expect(session.top, isNull);
    expect(session.entries, isEmpty);
  });
}
