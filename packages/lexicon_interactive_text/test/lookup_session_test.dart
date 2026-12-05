import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:test/test.dart';

final en = LanguageCode('en');
final src = StableId('src');

LookupEntry entry(String word, List<String> lexemeIds) {
  final token = Token(text: word, start: 0, end: word.length, language: en);
  final ctx = LookupContext(
      token: token,
      surroundingText: word,
      sourceLanguage: en,
      kind: LookupContextKind.definition);
  return LookupEntry(
    result: LookupResult(
      token: token,
      context: ctx,
      candidates: [
        for (final id in lexemeIds)
          LookupCandidate(
            lexeme: Lexeme(
                id: StableId(id),
                lemma: word,
                languageCode: en,
                partOfSpeech: 'x',
                sourceRecordId: src),
            senses: const [],
            matchKind: LookupMatchKind.exactLemma,
            relevance: 0,
          ),
      ],
      isAmbiguous: lexemeIds.length > 1,
    ),
  );
}

void main() {
  test('push/back round trip returns to inactive; back keeps previous context', () {
    final a = entry('a', ['la']);
    final b = entry('b', ['lb']);
    var s = LookupSession.empty();
    expect(s.isActive, isFalse);
    s = s.push(a).push(b);
    expect(s.depth, 2);
    s = s.back();
    expect(s.top!.context, a.context);
    expect(s.isActive, isTrue);
    s = s.back();
    expect(s.isActive, isFalse);
  });

  test('push is immutable', () {
    final s0 = LookupSession.empty();
    s0.push(entry('a', ['la']));
    expect(s0.isActive, isFalse);
  });

  test('ambiguous entry keeps candidates and selected candidate', () {
    final s = LookupSession.empty()
        .push(entry('bank', ['b1', 'b2']))
        .selectCandidate(1);
    expect(s.top!.candidates, hasLength(2));
    expect(s.top!.selectedStableId, StableId('b2'));
  });

  test('open in full page emits intent with id and ends session', () async {
    final c = LookupSessionController();
    final emitted = <OpenFullPageIntent>[];
    c.intents.listen(emitted.add);
    c.tap('p1', entry('a', ['la']));
    c.tap('p1', entry('b', ['lb']));
    final intent = c.openInFullPage('p1');
    await Future<void>.delayed(Duration.zero);
    expect(intent, OpenFullPageIntent(StableId('lb')));
    expect(emitted, [intent]);
    expect(c.isActive('p1'), isFalse);
    await c.dispose();
  });

  test('controller keeps one session per page', () {
    final c = LookupSessionController();
    c.tap('p1', entry('a', ['la']));
    c.tap('p1', entry('b', ['lb']));
    c.tap('p2', entry('c', ['lc']));
    expect(c.sessionFor('p1').depth, 2);
    expect(c.sessionFor('p2').depth, 1);
    c.back('p2');
    expect(c.isActive('p2'), isFalse);
    expect(c.isActive('p1'), isTrue);
  });
}
