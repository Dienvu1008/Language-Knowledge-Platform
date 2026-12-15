/// Chinese word segmentation (chinese-language D4, D6).
library;

import 'language_strategy.dart';

/// One token of a segmentation: code-unit offsets into the text.
typedef SegmentSpan = ({int start, int end});

/// Splits text written without spaces into the most probable sequence of
/// Words.
///
/// A Word of the dictionary ([isWord]) scores its Zipf value minus 9, the
/// log10 of its probability ([zipf]; [defaultZipf] when the Word has none,
/// e.g. a User_Entry). A character that is no Word scores [unknownPenalty].
/// The segmentation with the highest total wins; ties go to fewer tokens,
/// then to the longer first token. Words are at most [maxWordLength]
/// characters. The result does not depend on anything but the inputs.
///
/// Works on Unicode code points, so characters outside the Basic
/// Multilingual Plane (CJK Extension B) count as one character.
final class ChineseSegmenter {
  ChineseSegmenter({
    required this.isWord,
    this.zipf,
    this.defaultZipf = 3.0,
    this.unknownPenalty = -12.0,
    this.maxWordLength = 8,
  }) {
    if (maxWordLength < 1) {
      throw ArgumentError.value(maxWordLength, 'maxWordLength');
    }
  }

  final bool Function(String word) isWord;
  final double? Function(String word)? zipf;
  final double defaultZipf;
  final double unknownPenalty;
  final int maxWordLength;

  /// Score of [text] as one token: a Word's log10 probability, or
  /// [unknownPenalty] for a single character that is no Word; null when
  /// [text] has two or more characters and is no Word.
  double? tokenScore(String text, {required bool single}) {
    if (isWord(text)) return (zipf?.call(text) ?? defaultZipf) - 9;
    return single ? unknownPenalty : null;
  }

  /// Tokens of [text] as code-unit spans, covering it without gaps.
  List<SegmentSpan> segment(String text) {
    // Code-unit offset of every code point, plus the end.
    final offsets = <int>[];
    for (var i = 0; i < text.length;) {
      offsets.add(i);
      final c = text.codeUnitAt(i);
      i += (c >= 0xD800 && c <= 0xDBFF && i + 1 < text.length) ? 2 : 1;
    }
    final n = offsets.length;
    offsets.add(text.length);
    if (n == 0) return const [];

    // best[i]: the best segmentation of the code points i..n-1.
    final score = List<double>.filled(n + 1, 0);
    final tokens = List<int>.filled(n + 1, 0);
    final next = List<int>.filled(n + 1, n);
    for (var i = n - 1; i >= 0; i--) {
      double? bestScore;
      var bestTokens = 0, bestEnd = i + 1;
      // Longest first, so that on a full tie the longer token stays.
      final last = i + maxWordLength < n ? i + maxWordLength : n;
      for (var j = last; j > i; j--) {
        final w = text.substring(offsets[i], offsets[j]);
        final s = tokenScore(w, single: j == i + 1);
        if (s == null) continue;
        final total = s + score[j];
        final count = 1 + tokens[j];
        if (bestScore == null ||
            total > bestScore ||
            (total == bestScore && count < bestTokens)) {
          bestScore = total;
          bestTokens = count;
          bestEnd = j;
        }
      }
      score[i] = bestScore!;
      tokens[i] = bestTokens;
      next[i] = bestEnd;
    }
    return [
      for (var i = 0; i < n; i = next[i])
        (start: offsets[i], end: offsets[next[i]]),
    ];
  }

  /// [text] split into token strings.
  List<String> split(String text) => [
        for (final s in segment(text)) text.substring(s.start, s.end),
      ];

  /// Total score of [tokens] (the sum of [tokenScore]), or null when a
  /// token of two or more characters is no Word.
  double? scoreOf(List<String> tokens) {
    var total = 0.0;
    for (final t in tokens) {
      final s = tokenScore(t, single: t.runes.length == 1);
      if (s == null) return null;
      total += s;
    }
    return total;
  }
}

/// Chinese text: words as [DefaultUnicodeStrategy] finds them, with every
/// run of Han characters split by [segmenter] (chinese-language D6). Latin
/// words and digits inside Chinese text stay whole.
final class ChineseStrategy implements LanguageStrategy {
  ChineseStrategy(this.segmenter);

  final ChineseSegmenter segmenter;
  static const _words = DefaultUnicodeStrategy();

  @override
  List<TextSpanToken> tokenize(String text) {
    final out = <TextSpanToken>[];
    for (final w in _words.tokenize(text)) {
      // Split the word into Han and other runs.
      var runStart = w.start;
      bool? runHan;
      void flush(int end) {
        if (end <= runStart) return;
        if (runHan == true) {
          for (final s in segmenter.segment(text.substring(runStart, end))) {
            out.add(TextSpanToken(
                text: text.substring(runStart + s.start, runStart + s.end),
                start: runStart + s.start,
                end: runStart + s.end));
          }
        } else {
          out.add(TextSpanToken(
              text: text.substring(runStart, end), start: runStart, end: end));
        }
      }

      for (var i = w.start; i < w.end;) {
        final rune = _runeAt(text, i);
        final width = rune > 0xFFFF ? 2 : 1;
        final han = isHanRune(rune);
        if (runHan != null && han != runHan) {
          flush(i);
          runStart = i;
        }
        runHan = han;
        i += width;
      }
      flush(w.end);
    }
    return out;
  }

  static int _runeAt(String s, int i) {
    final c = s.codeUnitAt(i);
    if (c >= 0xD800 && c <= 0xDBFF && i + 1 < s.length) {
      final d = s.codeUnitAt(i + 1);
      if (d >= 0xDC00 && d <= 0xDFFF) {
        return 0x10000 + ((c - 0xD800) << 10) + (d - 0xDC00);
      }
    }
    return c;
  }

  @override
  String normalize(String text) => _words.normalize(text);
}

/// Whether [rune] is a Han character (CJK Unified Ideographs and their
/// extensions, compatibility ideographs).
bool isHanRune(int rune) =>
    (rune >= 0x4E00 && rune <= 0x9FFF) ||
    (rune >= 0x3400 && rune <= 0x4DBF) ||
    (rune >= 0x20000 && rune <= 0x323AF) ||
    (rune >= 0xF900 && rune <= 0xFAFF) ||
    (rune >= 0x2F800 && rune <= 0x2FA1F) ||
    rune == 0x3007;
