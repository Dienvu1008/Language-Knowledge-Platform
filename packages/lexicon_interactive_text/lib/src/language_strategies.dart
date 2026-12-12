import 'package:lexicon_core/lexicon_core.dart';

import 'german.dart';

/// Answers whether a normalized expression (lowercase, single-space separated)
/// is a known multiword headword, phrasal verb or collocation.
///
/// Supplied by the LookupEngine from the Knowledge_Database.
typedef MultiwordLookup = bool Function(String normalizedExpression);

/// A [MultiwordLookup] backed by a fixed set of already-normalized expressions.
MultiwordLookup multiwordLookupFromSet(Set<String> expressions) => expressions.contains;

/// Shared greedy longest-match logic: base words are merged into the longest
/// run of adjacent words (separated only by whitespace) that [lookup] knows.
abstract base class _MultiwordStrategy implements LanguageStrategy {
  _MultiwordStrategy({MultiwordLookup? lookup, required this.maxWords})
      : _lookup = lookup ?? ((_) => false);

  final MultiwordLookup _lookup;

  /// Maximum number of base words in one matched expression.
  final int maxWords;

  static final RegExp _blank = RegExp(r'^\s+$', unicode: true);
  static final RegExp _spaces = RegExp(r'\s+', unicode: true);

  /// Word-level segmentation, implemented per language.
  List<TextSpanToken> segmentWords(String text);

  @override
  String normalize(String text) => text.trim().replaceAll(_spaces, ' ').toLowerCase();

  @override
  List<TextSpanToken> tokenize(String text) {
    final words = segmentWords(text);
    final out = <TextSpanToken>[];
    var i = 0;
    while (i < words.length) {
      var matchedEnd = i; // index of last word in the longest match
      var n = 1;
      for (; n < maxWords && i + n < words.length; n++) {
        // Words must be separated by whitespace only.
        final gap = text.substring(words[i + n - 1].end, words[i + n].start);
        if (!_blank.hasMatch(gap)) break;
      }
      // n is now the longest candidate length; try longest first.
      for (var len = n; len >= 2; len--) {
        final first = words[i];
        final last = words[i + len - 1];
        final candidate = normalize(text.substring(first.start, last.end));
        if (_lookup(candidate)) {
          matchedEnd = i + len - 1;
          break;
        }
      }
      final first = words[i];
      final last = words[matchedEnd];
      out.add(matchedEnd == i
          ? first
          : TextSpanToken(
              text: text.substring(first.start, last.end),
              start: first.start,
              end: last.end,
            ));
      i = matchedEnd + 1;
    }
    return out;
  }
}

/// English: Unicode word-boundary segmentation (keeping contractions and
/// hyphenated words whole) plus greedy longest matching of multiword
/// expressions, phrasal verbs and collocations (Requirements 6.1, 6.2, 6.4, 20.2).
final class EnglishStrategy extends _MultiwordStrategy {
  EnglishStrategy({super.lookup, super.maxWords = 6});

  static const _base = DefaultUnicodeStrategy();

  @override
  List<TextSpanToken> segmentWords(String text) => _base.tokenize(text);

  @override
  String normalize(String text) =>
      super.normalize(text).replaceAll('’', "'");
}

/// Vietnamese: every whitespace-delimited syllable is a token, and runs of
/// syllables are merged by greedy longest match against known multi-syllable
/// headwords (e.g. "sinh viên", "xe đạp") (Requirements 6.1, 6.2, 20.2).
final class VietnameseStrategy extends _MultiwordStrategy {
  VietnameseStrategy({super.lookup, super.maxWords = 4});

  static final RegExp _syllable = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

  @override
  List<TextSpanToken> segmentWords(String text) => [
        for (final m in _syllable.allMatches(text))
          TextSpanToken(text: m.group(0)!, start: m.start, end: m.end),
      ];
}

/// Registers the English (`en`) and Vietnamese (`vi`) strategies in [registry].
///
/// [englishLookup] / [vietnameseLookup] supply known multiword headwords.
void registerBuiltInStrategies(
  LanguageStrategyRegistry registry, {
  MultiwordLookup? englishLookup,
  MultiwordLookup? vietnameseLookup,
  MultiwordLookup? germanLookup,
}) {
  registry
    ..register(LanguageCode('en'), EnglishStrategy(lookup: englishLookup))
    ..register(LanguageCode('vi'), VietnameseStrategy(lookup: vietnameseLookup))
    ..register(LanguageCode('de'), GermanStrategy(lookup: germanLookup));
}
