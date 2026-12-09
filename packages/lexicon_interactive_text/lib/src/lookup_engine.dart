import 'package:lexicon_core/lexicon_core.dart';

import 'stop_words.dart';

/// A lookup-able span of text (Requirement 6.1): surface text, character
/// offsets and language.
final class Token {
  const Token({
    required this.text,
    required this.start,
    required this.end,
    required this.language,
  });

  final String text;
  final int start;
  final int end;
  final LanguageCode language;

  @override
  bool operator ==(Object other) =>
      other is Token &&
      other.text == text &&
      other.start == start &&
      other.end == end &&
      other.language == language;

  @override
  int get hashCode => Object.hash(text, start, end, language);

  @override
  String toString() => 'Token($text, $start, $end, $language)';
}

/// Where a lookup originated (Requirement 6.8).
enum LookupContextKind {
  definition,
  translation,
  example,
  usageNote,
  relationDescription,
}

/// The tuple of token, surrounding sentence, source language and originating
/// content kind.
final class LookupContext {
  const LookupContext({
    required this.token,
    required this.surroundingText,
    required this.sourceLanguage,
    required this.kind,
  });

  final Token token;
  final String surroundingText;
  final LanguageCode sourceLanguage;
  final LookupContextKind kind;

  @override
  bool operator ==(Object other) =>
      other is LookupContext &&
      other.token == token &&
      other.surroundingText == surroundingText &&
      other.sourceLanguage == sourceLanguage &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(token, surroundingText, sourceLanguage, kind);

  @override
  String toString() => 'LookupContext($kind, $token)';
}

/// How a candidate was matched, in resolution order (Requirement 6.4, 6.6).
enum LookupMatchKind { multiword, exactLemma, inflectedForm }

/// One matching Lexeme with its senses ordered by relevance to the context.
final class LookupCandidate {
  LookupCandidate({
    required this.lexeme,
    required List<WordSense> senses,
    required this.matchKind,
    required this.relevance,
  }) : senses = List.unmodifiable(senses);

  final Lexeme lexeme;
  final List<WordSense> senses;
  final LookupMatchKind matchKind;

  /// Context relevance score; higher is more relevant.
  final int relevance;
}

/// Result of [LookupEngine.lookupToken]. [context] is always the context
/// supplied in the request (Requirement 6.7).
final class LookupResult {
  LookupResult({
    required this.token,
    required this.context,
    required List<LookupCandidate> candidates,
    required this.isAmbiguous,
  }) : candidates = List.unmodifiable(candidates);

  final Token token;
  final LookupContext context;

  /// Candidates ordered: multiword first, then by context relevance.
  final List<LookupCandidate> candidates;
  final bool isAmbiguous;

  bool get isNotFound => candidates.isEmpty;
}

/// UI-free token lookup (Requirement 6.11). Never calls the AI_Engine (6.10).
abstract interface class LookupEngine {
  List<Token> tokenize(String text, LanguageCode sourceLanguage);

  Future<LookupResult> lookupToken(
    Token token,
    String surroundingText,
    LanguageCode sourceLanguage,
    LookupContext context,
  );
}

/// [LookupEngine] backed by the lexicon_core repository interfaces.
final class DefaultLookupEngine implements LookupEngine {
  DefaultLookupEngine({
    required LanguageStrategyRegistry strategies,
    required LexemeRepository lexemes,
    required WordSenseRepository senses,
    Map<String, Set<String>> stopWords = defaultStopWords,
  })  : _strategies = strategies,
        _lexemes = lexemes,
        _senses = senses,
        _stopWords = {for (final s in stopWords.values) ...s};

  final LanguageStrategyRegistry _strategies;

  /// Function words of every configured language, ignored when scoring
  /// senses against the surrounding text (glosses may be in a language other
  /// than the text's). See [defaultStopWords].
  final Set<String> _stopWords;
  final LexemeRepository _lexemes;
  final WordSenseRepository _senses;

  static final RegExp _wordRe = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

  @override
  List<Token> tokenize(String text, LanguageCode sourceLanguage) => [
        for (final s in _strategies.forLanguage(sourceLanguage).tokenize(text))
          Token(
              text: s.text,
              start: s.start,
              end: s.end,
              language: sourceLanguage),
      ];

  @override
  Future<LookupResult> lookupToken(
    Token token,
    String surroundingText,
    LanguageCode sourceLanguage,
    LookupContext context,
  ) async {
    final strategy = _strategies.forLanguage(sourceLanguage);
    final found = <LookupCandidate>[];
    final seen = <StableId>{};

    final contextWords = _words(strategy, surroundingText)
      ..removeAll(_words(strategy, token.text))
      ..removeAll(_stopWords);

    Future<void> add(List<Lexeme> lexemes, LookupMatchKind kind) async {
      for (final lx in lexemes) {
        if (!seen.add(lx.id)) continue;
        final senses = await _senses.getByLexeme(lx.id);
        final scored = [
          for (var i = 0; i < senses.length; i++)
            (senses[i], _score(strategy, senses[i], contextWords), i),
        ]..sort((a, b) =>
            b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$3.compareTo(b.$3));
        found.add(LookupCandidate(
          lexeme: lx,
          senses: [for (final s in scored) s.$1],
          matchKind: kind,
          relevance: scored.isEmpty ? 0 : scored.first.$2,
        ));
      }
    }

    Future<List<Lexeme>> byLemma(String text) async {
      final norm = strategy.normalize(text);
      final out = [
        ...await _lexemes.findByLemma(text, languageCode: sourceLanguage)
      ];
      if (norm != text) {
        out.addAll(
            await _lexemes.findByLemma(norm, languageCode: sourceLanguage));
      }
      return out;
    }

    // (1) multiword expression containing the token in the surrounding text.
    final multiword = _enclosingMultiword(strategy, token, surroundingText);
    if (multiword != null) {
      await add(await byLemma(multiword), LookupMatchKind.multiword);
    }
    final multiwordCount = found.length;

    // (2) exact lemma, else (3) inflected form resolved to its lemma.
    final exact = await byLemma(token.text);
    await add(exact, LookupMatchKind.exactLemma);
    if (found.length == multiwordCount) {
      final norm = strategy.normalize(token.text);
      final forms = [
        ...await _lexemes.findByForm(token.text, languageCode: sourceLanguage)
      ];
      if (norm != token.text) {
        forms.addAll(
            await _lexemes.findByForm(norm, languageCode: sourceLanguage));
      }
      await add(forms, LookupMatchKind.inflectedForm);
    }

    // Multiword entries stay first; the rest is ordered by relevance. When
    // the context does not decide, the lexeme with more senses comes first:
    // a word's common use usually has the most senses (the pronoun "tôi"
    // before the verb "tôi" "to temper"), while repository order is
    // effectively arbitrary. Remaining ties keep repository order.
    final indexed = [for (var i = 0; i < found.length; i++) (found[i], i)];
    final tail = indexed.skip(multiwordCount).toList()
      ..sort((a, b) {
        if (b.$1.relevance != a.$1.relevance) {
          return b.$1.relevance.compareTo(a.$1.relevance);
        }
        final bySenses = b.$1.senses.length.compareTo(a.$1.senses.length);
        return bySenses != 0 ? bySenses : a.$2.compareTo(b.$2);
      });
    final ordered = [...found.take(multiwordCount), for (final t in tail) t.$1];

    final senseCount = ordered.fold<int>(0, (n, c) => n + c.senses.length);
    return LookupResult(
      token: token,
      context: context,
      candidates: ordered,
      isAmbiguous: ordered.length > 1 || senseCount > 1,
    );
  }

  Set<String> _words(LanguageStrategy strategy, String text) => {
        for (final m in _wordRe.allMatches(text))
          strategy.normalize(m.group(0)!),
      };

  int _score(
      LanguageStrategy strategy, WordSense sense, Set<String> contextWords) {
    if (contextWords.isEmpty) return 0;
    return _words(strategy, sense.definitionText)
        .intersection(contextWords)
        .length;
  }

  /// Normalized text of the multiword span in [surroundingText] that contains
  /// [token] (and is longer than it), or null.
  String? _enclosingMultiword(
      LanguageStrategy strategy, Token token, String surroundingText) {
    var start = token.start;
    var end = token.end;
    final fits = start >= 0 &&
        end <= surroundingText.length &&
        start < end &&
        surroundingText.substring(start, end) == token.text;
    if (!fits) {
      final i = surroundingText.indexOf(token.text);
      if (i < 0) return null;
      start = i;
      end = i + token.text.length;
    }
    for (final span in strategy.tokenize(surroundingText)) {
      if (span.start <= start && span.end >= end) {
        final isMulti = (span.end - span.start) > (end - start) &&
            span.text.contains(RegExp(r'\s'));
        return isMulti ? strategy.normalize(span.text) : null;
      }
    }
    return null;
  }
}
