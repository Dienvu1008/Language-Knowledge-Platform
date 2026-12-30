import 'package:lexicon_core/lexicon_core.dart';

import 'german.dart';
import 'language_strategies.dart' show EnglishStrategy;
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
///
/// [separableVerb] and [compoundPart] are German only (german-language
/// Requirement 3.2, 3.3); [characterPart] is for segmented languages
/// (Chinese, chinese-language D8).
enum LookupMatchKind {
  multiword,
  exactLemma,
  inflectedForm,
  separableVerb,
  compoundPart,

  /// One character of a Word of two or more characters, itself a Word.
  characterPart,
}

/// What a [DefaultLookupEngine] needs for compound splitting and separable
/// verbs in one language (german-language D4 to D6). [isWord] answers for an
/// exact single-word lemma of the installed packs and the user dictionary;
/// [frequency] breaks ties between compound splits.
final class CompoundLookupSupport {
  CompoundLookupSupport({
    required this.isWord,
    this.frequency,
    this.separableParticles = germanSeparableParticles,
  }) : splitter = CompoundSplitter(isWord: isWord, frequency: frequency);

  final bool Function(String word) isWord;
  final double Function(String word)? frequency;
  final Set<String> separableParticles;
  final CompoundSplitter splitter;
}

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
    this.compound,
    this.phrase,
  }) : candidates = List.unmodifiable(candidates);

  final Token token;
  final LookupContext context;

  /// The split of [token] when the candidates are its compound parts.
  final CompoundSplit? compound;

  /// The span of the surrounding text that the [LookupMatchKind.multiword]
  /// candidates belong to, when it is longer than [token]: the multiword
  /// expression containing the token, or a phrasal verb with an inflected
  /// verb ("looked up" for the token "looked" or "up", "picked it up"
  /// including its object). Null otherwise; in particular when [token] is
  /// itself the whole expression ("give up"). An app can highlight it.
  final Token? phrase;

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
    Map<String, CompoundLookupSupport> compoundSupport = const {},
  })  : _strategies = strategies,
        _lexemes = lexemes,
        _senses = senses,
        _stopWords = stopWords,
        _compound = compoundSupport;

  final LanguageStrategyRegistry _strategies;

  /// Compound and separable-verb support by primary language subtag.
  final Map<String, CompoundLookupSupport> _compound;

  /// Function words by language, ignored when scoring senses against the
  /// surrounding text: those of the text's language and those of the
  /// sense's definition language. Per language, since a function word of
  /// one language can be a content word of another (German "die", English
  /// "die"). See [defaultStopWords].
  final Map<String, Set<String>> _stopWords;

  Set<String> _stopsOf(LanguageCode l) => _stopWords[l.language] ?? const {};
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
      ..removeAll(_stopsOf(sourceLanguage));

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

    // Lexemes having a form, read once per text within this lookup: (1b)
    // and (3) ask for the same words.
    final formCache = <String, Future<List<Lexeme>>>{};
    Future<List<Lexeme>> formsOf(String text) => formCache[text] ??=
        _lexemes.findByForm(text, languageCode: sourceLanguage);

    // (1) multiword expression containing the token in the surrounding text.
    Token? phrase;
    final multiword = _enclosingMultiword(strategy, token, surroundingText);
    if (multiword != null) {
      await add(await byLemma(multiword.$1), LookupMatchKind.multiword);
      phrase = _span(surroundingText, multiword.$2, multiword.$3, token);
    } else if (strategy is EnglishStrategy) {
      // (1b) English phrasal verb whose verb is inflected ("looked up",
      // "gave up", "picked it up"), Quick Lookup L9b. Contiguous base forms
      // are already one token (the tokenizer merges "give up").
      final verb = await _inflectedPhrasalVerb(
          strategy, token, surroundingText, sourceLanguage, formsOf);
      if (verb != null) {
        final before = found.length;
        // The phrase was found through a verb: its verb entries only
        // ("give up" is also an adjective, "pick up" a noun).
        await add([
          for (final lx in await byLemma(verb.$1))
            if (lx.partOfSpeech == 'verb') lx,
        ], LookupMatchKind.multiword);
        if (found.length > before) {
          phrase = _span(surroundingText, verb.$2, verb.$3, token);
        }
      }
    }
    final multiwordCount = found.length;

    // (2) exact lemma and (3) inflected form resolved to its lemma. Forms
    // are read even after an exact match: a form can also be a lemma of its
    // own, the adjective "looked" and the past tense of "look", or a
    // Traditional spelling that is another Word's Simplified lemma (乾).
    // Reading them only when nothing matched hid "look" (Requirement 6.6).
    // Vietnamese does not inflect; its packs hold words that combine with
    // a lemma as `inflection` forms ("cái" is a form of 919 lexemes in
    // 2026.12.18), so for Vietnamese forms are read only when nothing
    // else matched, as before 0.10.0.
    final exact = await byLemma(token.text);
    await add(exact, LookupMatchKind.exactLemma);
    final segmented = strategy is ChineseStrategy;
    if (found.length == multiwordCount ||
        !uninflectedLanguages.contains(sourceLanguage.language)) {
      final norm = strategy.normalize(token.text);
      final forms = [...await formsOf(token.text)];
      if (norm != token.text) forms.addAll(await formsOf(norm));
      await add(forms, LookupMatchKind.inflectedForm);
    }

    // German only (german-language D5, D6): (4) the separable verb the token
    // belongs to, (5) when nothing matched, the parts of a compound.
    CompoundSplit? compound;
    final support = _compound[sourceLanguage.language];
    if (support != null) {
      for (final verb in await _separableVerbs(
          support, token, surroundingText, sourceLanguage)) {
        await add(
            await _lexemes.findByLemma(verb, languageCode: sourceLanguage),
            LookupMatchKind.separableVerb);
      }
      if (found.isEmpty) {
        final split = support.splitter.split(token.text);
        if (split != null) {
          for (final part in split.parts) {
            await add(await byLemma(part), LookupMatchKind.compoundPart);
          }
          if (found.isNotEmpty) compound = split;
        }
      }
    }

    // Chinese (chinese-language D8): (6) each character of a Word of two or
    // more characters that is itself a Word, by lemma or Traditional form.
    if (segmented && token.text.runes.length > 1) {
      for (final rune in token.text.runes) {
        final c = String.fromCharCode(rune);
        if (!isHanRune(rune)) continue;
        final byChar = await byLemma(c);
        await add(
            byChar.isNotEmpty
                ? byChar
                : await _lexemes.findByForm(c, languageCode: sourceLanguage),
            LookupMatchKind.characterPart);
      }
    }

    // Multiword entries stay first, then separable verbs (they come before
    // the stem's own entry); the rest is ordered by relevance. When
    // the context does not decide, the lexeme with more senses comes first:
    // a word's common use usually has the most senses (the pronoun "tôi"
    // before the verb "tôi" "to temper"), while repository order is
    // effectively arbitrary. Remaining ties keep repository order.
    // Compound parts keep the order of the word.
    bool fixed(LookupCandidate c) =>
        c.matchKind == LookupMatchKind.separableVerb ||
        c.matchKind == LookupMatchKind.compoundPart ||
        c.matchKind == LookupMatchKind.characterPart;
    final indexed = [for (var i = 0; i < found.length; i++) (found[i], i)];
    final separable = [
      for (final c in found.skip(multiwordCount))
        if (c.matchKind == LookupMatchKind.separableVerb) c,
    ];
    final parts = [
      for (final c in found)
        if (c.matchKind == LookupMatchKind.compoundPart ||
            c.matchKind == LookupMatchKind.characterPart)
          c,
    ];
    final tail = indexed.skip(multiwordCount).where((t) => !fixed(t.$1)).toList()
      ..sort((a, b) {
        if (b.$1.relevance != a.$1.relevance) {
          return b.$1.relevance.compareTo(a.$1.relevance);
        }
        final bySenses = b.$1.senses.length.compareTo(a.$1.senses.length);
        return bySenses != 0 ? bySenses : a.$2.compareTo(b.$2);
      });
    final ordered = [
      ...found.take(multiwordCount),
      ...separable,
      for (final t in tail) t.$1,
      ...parts,
    ];

    // Character parts are extra reading, not alternatives to the Word.
    final words = [
      for (final c in ordered)
        if (c.matchKind != LookupMatchKind.characterPart) c,
    ];
    final main = words.isEmpty ? ordered : words;
    final senseCount = main.fold<int>(0, (n, c) => n + c.senses.length);
    return LookupResult(
      token: token,
      context: context,
      candidates: ordered,
      isAmbiguous: main.length > 1 || senseCount > 1,
      compound: compound,
      phrase: phrase,
    );
  }

  /// [start]..[end] of [text] as a token in [token]'s language, or null when
  /// it is [token] itself.
  static Token? _span(String text, int start, int end, Token token) =>
      start == token.start && end == token.end
          ? null
          : Token(
              text: text.substring(start, end),
              start: start,
              end: end,
              language: token.language);

  /// English particles and prepositions that follow the verb of a phrasal
  /// verb. A tapped word other than the verb must be one of them for (1b)
  /// to look back for a verb; this keeps the extra queries to taps that can
  /// be part of a phrasal verb. Which phrases exist is decided by the
  /// packs' multiword headwords, not by this list.
  static const englishParticles = {
    'about', 'across', 'after', 'ahead', 'along', 'apart', 'around', 'aside',
    'at', 'away', 'back', 'behind', 'by', 'down', 'for', 'forth', 'forward',
    'from', 'in', 'into', 'of', 'off', 'on', 'onto', 'out', 'over', 'past',
    'round', 'through', 'to', 'together', 'under', 'up', 'upon', 'with',
    'without', //
  };

  /// Object pronouns that may stand between a verb and its particle
  /// ("picked it up"). A noun phrase there ("picked the book up") is not
  /// recognized.
  static const englishObjectPronouns = {
    'it', 'them', 'him', 'her', 'me', 'us', 'you', 'this', 'that', 'one', //
  };

  /// The phrasal verb in [surroundingText] that [token] belongs to, with its
  /// verb inflected or, when an object pronoun stands between verb and
  /// particle, in its base form: `(lemma, start, end)` of the whole span,
  /// or null (Quick Lookup L9b, ADR 0018).
  ///
  /// The verb is either the token's first word, or, when that word is one
  /// of [englishParticles], a word one or two words before it, with only
  /// particles or one of [englishObjectPronouns] in between. The verb's
  /// lemmas come from `LexemeForm` ([formsOf], shared with step (3)), and,
  /// with a pronoun in between, from the word itself as a lemma; only verb
  /// lexemes count. Each lemma followed by the next words of the clause
  /// (without the pronoun) is checked against the strategy's multiword
  /// headwords, longest first, and must reach the token's first word.
  /// Words must be separated by whitespace only.
  Future<(String, int, int)?> _inflectedPhrasalVerb(
      EnglishStrategy strategy,
      Token token,
      String surroundingText,
      LanguageCode language,
      Future<List<Lexeme>> Function(String text) formsOf) async {
    final words = _wordRe.allMatches(surroundingText).toList();
    final at = _firstWordOf(words, token, surroundingText);
    if (at < 0) return null;
    bool joined(int i) =>
        i + 1 < words.length &&
        surroundingText
            .substring(words[i].end, words[i + 1].start)
            .trim()
            .isEmpty;
    String lower(int i) => strategy.normalize(words[i].group(0)!);
    bool pronounGapAfter(int v) =>
        v + 2 < words.length &&
        joined(v) &&
        joined(v + 1) &&
        englishObjectPronouns.contains(lower(v + 1)) &&
        englishParticles.contains(lower(v + 2));

    // Verb positions to try, nearest first: (index, pronoun after it).
    final verbs = <(int, bool)>[
      if (joined(at)) (at, false),
      if (pronounGapAfter(at)) (at, true),
    ];
    if (englishParticles.contains(lower(at))) {
      for (var v = at - 1; v >= 0 && v >= at - 2; v--) {
        if (!joined(v)) break;
        final between = [for (var i = v + 1; i < at; i++) lower(i)];
        if (between.every(englishParticles.contains)) {
          verbs.add((v, false));
        } else if (between.length == 1 &&
            englishObjectPronouns.contains(between.single)) {
          // Both readings, as for a tap on the verb, so that the verb and
          // the particle give the same phrase.
          verbs
            ..add((v, true))
            ..add((v, false));
        }
      }
    }
    if (verbs.isEmpty) return null;

    Future<Set<String>> verbLemmas(int i, {required bool base}) async {
      final word = words[i].group(0)!;
      final low = word.toLowerCase();
      final lexemes = [
        ...await formsOf(word),
        if (low != word) ...await formsOf(low),
        // A contiguous base form is one token already ("give up"); with a
        // pronoun in between ("pick it up") the word itself is the lemma.
        if (base) ...await _lexemes.findByLemma(low, languageCode: language),
      ];
      return {
        for (final lx in lexemes)
          if (lx.partOfSpeech == 'verb') strategy.normalize(lx.lemma),
      };
    }

    // Every reading's longest phrase; the one reaching furthest wins, and on
    // a tie the reading with the pronoun as object ("picked it up" is
    // "pick up", not the headword "pick it up", "to go faster").
    final maxRest = strategy.maxWords - 1;
    (String, int, int, bool)? best;
    for (final (v, pronoun) in verbs) {
      final firstRest = v + (pronoun ? 2 : 1);
      if (firstRest >= words.length) continue;
      // The rest of the clause after the verb (and the pronoun).
      var last = firstRest;
      while (last + 1 < firstRest + maxRest && joined(last)) {
        last++;
      }
      for (final head in await verbLemmas(v, base: pronoun)) {
        for (var end = last; end >= firstRest && end >= at; end--) {
          final rest = [for (var i = firstRest; i <= end; i++) lower(i)];
          final candidate = '$head ${rest.join(' ')}';
          final spans = strategy.tokenize(candidate);
          if (spans.length != 1 || spans.single.text != candidate) continue;
          final b = best;
          if (b == null ||
              words[end].end > b.$3 ||
              (words[end].end == b.$3 && pronoun && !b.$4)) {
            best = (candidate, words[v].start, words[end].end, pronoun);
          }
          break; // Longest for this head.
        }
      }
    }
    final b = best;
    return b == null ? null : (b.$1, b.$2, b.$3);
  }

  /// Index in [words] of the first word of [token] in [text], or -1.
  static int _firstWordOf(List<RegExpMatch> words, Token token, String text) {
    var start = token.start;
    final fits = start >= 0 &&
        token.end <= text.length &&
        start < token.end &&
        text.substring(start, token.end) == token.text;
    if (!fits) {
      start = text.indexOf(token.text);
      if (start < 0) return -1;
    }
    return words.indexWhere((m) => m.start >= start);
  }

  /// Words around the token considered for a separable verb.
  static const int _clauseWindow = 12;

  /// Separable verbs the token belongs to in [surroundingText] (D6).
  Future<List<String>> _separableVerbs(CompoundLookupSupport support,
      Token token, String surroundingText, LanguageCode language) async {
    final words = _wordRe.allMatches(surroundingText).toList();
    var index = words.indexWhere(
        (m) => m.start == token.start && m.group(0) == token.text);
    if (index < 0) index = words.indexWhere((m) => m.group(0) == token.text);
    if (index < 0) return const [];
    final lo = index - _clauseWindow < 0 ? 0 : index - _clauseWindow;
    final hi = index + _clauseWindow + 1 > words.length
        ? words.length
        : index + _clauseWindow + 1;
    final window = words.sublist(lo, hi);
    final tokens = [for (final m in window) m.group(0)!];
    final breaks = <int>{
      for (var i = 0; i < window.length - 1; i++)
        if (surroundingText
            .substring(window[i].end, window[i + 1].start)
            .trim()
            .isNotEmpty)
          i,
    };
    final at = index - lo;
    // Verb lemmas are needed for every word of the clause when the token is
    // a particle, else only for the token itself.
    final isParticle =
        support.separableParticles.contains(tokens[at].toLowerCase());
    final lemmas = <String, Set<String>>{};
    for (var i = 0; i < tokens.length; i++) {
      if (!isParticle && i != at) continue;
      final w = tokens[i];
      if (lemmas.containsKey(w)) continue;
      final lower = w.toLowerCase();
      final lexemes = [
        ...await _lexemes.findByForm(w, languageCode: language),
        ...await _lexemes.findByLemma(w, languageCode: language),
        if (lower != w) ...[
          ...await _lexemes.findByForm(lower, languageCode: language),
          ...await _lexemes.findByLemma(lower, languageCode: language),
        ],
      ];
      lemmas[w] = {
        for (final lx in lexemes)
          if (lx.partOfSpeech == 'verb') lx.lemma.toLowerCase(),
      };
    }
    return resolveSeparableVerb(
      tokens: tokens,
      breaks: breaks,
      index: at,
      verbLemmas: (w) => lemmas[w] ?? const {},
      isWord: support.isWord,
      particles: support.separableParticles,
    );
  }

  Set<String> _words(LanguageStrategy strategy, String text) => {
        for (final m in _wordRe.allMatches(text))
          strategy.normalize(m.group(0)!),
      };

  int _score(
      LanguageStrategy strategy, WordSense sense, Set<String> contextWords) {
    if (contextWords.isEmpty) return 0;
    return (_words(strategy, sense.definitionText)
          ..removeAll(_stopsOf(sense.definitionLanguageCode)))
        .intersection(contextWords)
        .length;
  }

  /// Normalized text, start and end of the multiword span in
  /// [surroundingText] that contains [token] (and is longer than it), or
  /// null.
  (String, int, int)? _enclosingMultiword(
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
        return isMulti
            ? (strategy.normalize(span.text), span.start, span.end)
            : null;
      }
    }
    return null;
  }
}
