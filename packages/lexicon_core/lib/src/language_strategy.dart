import 'language_code.dart';

/// A contiguous slice of the source text produced by a [LanguageStrategy].
///
/// [start] and [end] are UTF-16 code-unit offsets into the original text,
/// with `0 <= start < end <= text.length` and `text == source.substring(start, end)`.
final class TextSpanToken {
  const TextSpanToken({required this.text, required this.start, required this.end})
      : assert(start >= 0),
        assert(end > start);

  final String text;
  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is TextSpanToken && other.text == text && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(text, start, end);

  @override
  String toString() => 'TextSpanToken($text, $start, $end)';
}

/// Per-language text processing (Requirements 20.2, 20.3).
abstract interface class LanguageStrategy {
  /// Splits [text] into tokens with offsets into [text].
  List<TextSpanToken> tokenize(String text);

  /// Returns the normalized form of [text] used for lookup and matching.
  String normalize(String text);
}

/// Language-agnostic fallback: Unicode word segmentation by character class,
/// and case-folding normalization.
final class DefaultUnicodeStrategy implements LanguageStrategy {
  const DefaultUnicodeStrategy();

  // A word is a run of letters/marks/numbers, optionally joined by an
  // apostrophe or hyphen between word characters (e.g. "don't", "well-known").
  static final RegExp _word = RegExp(
    r"[\p{L}\p{M}\p{N}]+(?:['’\-][\p{L}\p{M}\p{N}]+)*",
    unicode: true,
  );
  static final RegExp _spaces = RegExp(r'\s+', unicode: true);

  @override
  List<TextSpanToken> tokenize(String text) => [
        for (final m in _word.allMatches(text))
          TextSpanToken(text: m.group(0)!, start: m.start, end: m.end),
      ];

  @override
  String normalize(String text) => text.trim().replaceAll(_spaces, ' ').toLowerCase();
}

/// Maps [LanguageCode] to its [LanguageStrategy]; unregistered languages get
/// [fallback] (Requirement 20.3).
final class LanguageStrategyRegistry {
  LanguageStrategyRegistry({LanguageStrategy fallback = const DefaultUnicodeStrategy()})
      : _fallback = fallback;

  final LanguageStrategy _fallback;
  final Map<LanguageCode, LanguageStrategy> _strategies = {};

  /// Registers [strategy] for [language], replacing any existing one.
  void register(LanguageCode language, LanguageStrategy strategy) {
    _strategies[language] = strategy;
  }

  /// True if a strategy was explicitly registered for [language].
  bool isRegistered(LanguageCode language) => _strategies.containsKey(language);

  /// Returns the strategy for [language], or the fallback if none is registered.
  LanguageStrategy forLanguage(LanguageCode language) => _strategies[language] ?? _fallback;
}
