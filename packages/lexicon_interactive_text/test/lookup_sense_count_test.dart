// Task 19.2: when the context does not decide, the lexeme with more senses
// comes first instead of repository order (Requirement 6.5).
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:test/test.dart';

import 'lookup_engine_test.dart' show FakeLexemes, FakeSenses, en, lex, sense;

void main() {
  final strategies = LanguageStrategyRegistry();
  registerBuiltInStrategies(strategies);
  // Repository order puts the rare verb first, as on the real release.
  final engine = DefaultLookupEngine(
    strategies: strategies,
    lexemes:
        FakeLexemes([lex('river-v', 'river'), lex('river-n', 'river')], {}),
    senses: FakeSenses([
      sense(
          'v1', 'river-v', 'To improve a hand on the final card in poker.', 0),
      sense('n1', 'river-n', 'A large natural stream of water.', 0),
      sense('n2', 'river-n', 'A large and abundant stream of anything.', 1),
      sense('n3', 'river-n', 'A vertical blank space in typeset text.', 2),
    ]),
  );

  Future<List<String>> order(String text) async {
    final start = text.indexOf('river');
    final token =
        Token(text: 'river', start: start, end: start + 5, language: en);
    final r = await engine.lookupToken(
        token,
        text,
        en,
        LookupContext(
            token: token,
            surroundingText: text,
            sourceLanguage: en,
            kind: LookupContextKind.example));
    return [for (final c in r.candidates) c.lexeme.id.value];
  }

  test('with tied relevance the lexeme with more senses comes first', () async {
    expect(await order('She walked along the river.'), ['river-n', 'river-v']);
  });

  test('context relevance still wins over the number of senses', () async {
    expect(await order('He won on the river with the final card.'),
        ['river-v', 'river-n']);
  });
}
