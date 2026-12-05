import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:test/test.dart';

List<String> texts(List<TextSpanToken> t) => [for (final x in t) x.text];

void main() {
  group('EnglishStrategy', () {
    final known = {'look up', 'look up to', 'ice cream', 'by and large'};
    final s = EnglishStrategy(lookup: multiwordLookupFromSet(known));

    test('segments words, keeping contractions and hyphens', () {
      expect(texts(s.tokenize("Don't stop, well-known fact.")),
          ["Don't", 'stop', 'well-known', 'fact']);
    });

    test('without lookup, no multiword merging', () {
      expect(texts(EnglishStrategy().tokenize('look up')), ['look', 'up']);
    });

    test('greedy longest match prefers longer expression', () {
      expect(texts(s.tokenize('I look up to her')), ['I', 'look up to', 'her']);
      expect(texts(s.tokenize('I look up words')), ['I', 'look up', 'words']);
    });

    test('matching is case-insensitive and whitespace-normalized; offsets are exact', () {
      const text = 'Eat  Ice\tCream now';
      final t = s.tokenize(text);
      expect(texts(t), ['Eat', 'Ice\tCream', 'now']);
      for (final x in t) {
        expect(text.substring(x.start, x.end), x.text);
      }
    });

    test('does not match across punctuation', () {
      expect(texts(s.tokenize('look, up')), ['look', 'up']);
      expect(texts(s.tokenize('ice. cream')), ['ice', 'cream']);
    });

    test('longer than maxWords is not matched', () {
      final short = EnglishStrategy(lookup: (e) => e == 'by and large', maxWords: 2);
      expect(texts(short.tokenize('by and large')), ['by', 'and', 'large']);
    });

    test('normalize folds case, spaces and curly apostrophes', () {
      expect(s.normalize('  Don’t   Go '), "don't go");
    });

    test('empty input', () {
      expect(s.tokenize(''), isEmpty);
    });
  });

  group('VietnameseStrategy', () {
    final s = VietnameseStrategy(
        lookup: multiwordLookupFromSet({'sinh viên', 'xe đạp', 'xe đạp điện'}));

    test('splits into syllables without lookup', () {
      expect(texts(VietnameseStrategy().tokenize('Tôi là sinh viên')),
          ['Tôi', 'là', 'sinh', 'viên']);
    });

    test('merges known multi-syllable headwords, longest first', () {
      expect(texts(s.tokenize('Tôi là sinh viên')), ['Tôi', 'là', 'sinh viên']);
      expect(texts(s.tokenize('xe đạp điện của tôi')), ['xe đạp điện', 'của', 'tôi']);
      expect(texts(s.tokenize('xe đạp của tôi')), ['xe đạp', 'của', 'tôi']);
    });

    test('offsets map back to source', () {
      const text = 'Sinh viên giỏi';
      for (final x in s.tokenize(text)) {
        expect(text.substring(x.start, x.end), x.text);
      }
    });

    test('does not merge across punctuation', () {
      expect(texts(s.tokenize('sinh, viên')), ['sinh', 'viên']);
    });
  });

  test('registerBuiltInStrategies registers en and vi', () {
    final r = LanguageStrategyRegistry();
    registerBuiltInStrategies(r, englishLookup: (e) => e == 'look up');
    expect(r.isRegistered(LanguageCode('en')), isTrue);
    expect(r.isRegistered(LanguageCode('vi')), isTrue);
    expect(r.forLanguage(LanguageCode('en')), isA<EnglishStrategy>());
    expect(r.forLanguage(LanguageCode('vi')), isA<VietnameseStrategy>());
    expect(texts(r.forLanguage(LanguageCode('en')).tokenize('look up')), ['look up']);
    expect(r.forLanguage(LanguageCode('fr')), isA<DefaultUnicodeStrategy>());
  });
}
