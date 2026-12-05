import 'package:lexicon_core/src/language_code.dart';
import 'package:lexicon_core/src/language_strategy.dart';
import 'package:test/test.dart';

class _Upper implements LanguageStrategy {
  @override
  String normalize(String text) => text.toUpperCase();
  @override
  List<TextSpanToken> tokenize(String text) => [TextSpanToken(text: text, start: 0, end: text.length)];
}

void main() {
  final en = LanguageCode('en');
  final vi = LanguageCode('vi');

  test('falls back to DefaultUnicodeStrategy when unregistered', () {
    final r = LanguageStrategyRegistry();
    expect(r.isRegistered(en), isFalse);
    expect(r.forLanguage(en), isA<DefaultUnicodeStrategy>());
  });

  test('returns registered strategy only for its language', () {
    final r = LanguageStrategyRegistry()..register(vi, _Upper());
    expect(r.forLanguage(vi), isA<_Upper>());
    expect(r.forLanguage(en), isA<DefaultUnicodeStrategy>());
  });

  test('default tokenize yields offsets resolving to substrings', () {
    const text = "Don't  go, well-known xin chào!";
    final tokens = const DefaultUnicodeStrategy().tokenize(text);
    expect(tokens.map((t) => t.text), ["Don't", 'go', 'well-known', 'xin', 'chào']);
    for (final t in tokens) {
      expect(text.substring(t.start, t.end), t.text);
    }
  });

  test('default normalize trims, collapses whitespace, lowercases', () {
    expect(const DefaultUnicodeStrategy().normalize('  Hello \n World '), 'hello world');
  });
}
