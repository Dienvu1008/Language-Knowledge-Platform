import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';

final _en = LanguageCode('en');
final _src = StableId('src');

LookupEntry _entry(int i) {
  final word = 'w$i';
  final token = Token(text: word, start: 0, end: word.length, language: _en);
  final ctx = LookupContext(
      token: token,
      surroundingText: word,
      sourceLanguage: _en,
      kind: LookupContextKind.definition);
  return LookupEntry(
    result: LookupResult(
      token: token,
      context: ctx,
      candidates: [
        LookupCandidate(
          lexeme: Lexeme(
              id: StableId('l$i'),
              lemma: word,
              languageCode: _en,
              partOfSpeech: 'x',
              sourceRecordId: _src),
          senses: const [],
          matchKind: LookupMatchKind.exactLemma,
          relevance: 0,
        ),
      ],
      isAmbiguous: false,
    ),
  );
}

void main() {
  final explore = ExploreConfig();

  // Feature: language-knowledge-platform, Property 25: Back navigation semantics by stack depth
  // **Validates: Requirements 7.3, 7.4**
  Glados(any.intInRange(1, 15), explore).test(
      'back with depth > 1 removes exactly the top entry; with depth 1 ends the session',
      (depth) {
    final entries = [for (var i = 0; i < depth; i++) _entry(i)];
    var session = LookupSession.empty();
    for (final e in entries) {
      session = session.push(e);
    }
    expect(session.depth, depth);

    final after = session.back();
    if (depth > 1) {
      expect(after.isActive, isTrue);
      expect(after.depth, depth - 1);
      expect(after.entries, entries.sublist(0, depth - 1));
      expect(after.top, same(entries[depth - 2]));
      // Original session is unchanged (immutability).
      expect(session.depth, depth);
    } else {
      expect(after.isActive, isFalse);
      expect(after.entries, isEmpty);
    }
  });
}
