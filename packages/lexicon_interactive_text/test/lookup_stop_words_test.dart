// Context relevance must come from content words, not function words.
// Found on the real English-Vietnamese release: in "She ran to the bank of
// the river." the verb sense "To cover the embers of a fire ..." outranked
// the noun "The edge of a river ..." because "the", "of" and "to" matched.
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:test/test.dart';

import 'lookup_engine_test.dart' show FakeLexemes, FakeSenses, en, lex, sense;

void main() {
  final strategies = LanguageStrategyRegistry();
  registerBuiltInStrategies(strategies);
  // The verb comes first in repository order, as in the real release.
  final engine = DefaultLookupEngine(
    strategies: strategies,
    lexemes: FakeLexemes([lex('bank-v', 'bank'), lex('bank-n', 'bank')], {}),
    senses: FakeSenses([
      sense(
          'v1',
          'bank-v',
          'To cover the embers of a fire with ashes in order to retain heat.',
          0),
      sense('n1', 'bank-n',
          'An institution where one can place and borrow money.', 0),
      sense('n2', 'bank-n', 'The edge of a river, lake, or other watercourse.',
          1),
    ]),
  );

  Future<LookupResult> look(String text) {
    final start = text.indexOf('bank');
    final token =
        Token(text: 'bank', start: start, end: start + 4, language: en);
    return engine.lookupToken(
        token,
        text,
        en,
        LookupContext(
            token: token,
            surroundingText: text,
            sourceLanguage: en,
            kind: LookupContextKind.example));
  }

  test('a content word, not function words, picks the sense', () async {
    final r = await look('She ran to the bank of the river.');
    expect(r.candidates.first.lexeme.id.value, 'bank-n');
    expect(r.candidates.first.senses.first.id.value, 'n2');
  });

  test('another content word picks another sense', () async {
    final r = await look('He borrowed money from the bank.');
    expect(r.candidates.first.senses.first.id.value, 'n1');
  });

  test('with only function words around, the lexeme with more senses '
      'comes first (task 19.2)', () async {
    final r = await look('to the bank of');
    expect(r.candidates.map((c) => c.lexeme.id.value), ['bank-n', 'bank-v']);
  });
  test('Vietnamese function words are ignored too', () {
    expect(defaultStopWords['vi'], containsAll(['của', 'và', 'là']));
    expect(defaultStopWords['en'], isNot(contains('river')));
  });
}
