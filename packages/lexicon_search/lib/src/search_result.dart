import 'package:lexicon_core/lexicon_core.dart';

/// Kind of entity a [SearchResult] identifies.
enum SearchEntityType { lexeme, wordSense }

/// Field of the stored data that matched the query.
enum MatchedField {
  headword,
  translation,
  definition,

  /// An inflected or alternative form of the headword (`LexemeForm`), for
  /// example "children" for `child`. Added in 0.10.0.
  form,
}

/// How a result matched. Declaration order is the base ranking order
/// (earlier is better); Task 8.2 refines ordering using this and `bm25`.
enum MatchKind {
  /// Query equals the headword, including diacritics.
  exact,

  /// Query equals the headword only after Diacritic_Folding.
  exactFolded,

  /// Query is a prefix of the headword (diacritics preserved).
  prefix,

  /// Query is a prefix of the headword only after Diacritic_Folding.
  prefixFolded,

  /// Full-text match with diacritics preserved.
  text,

  /// Full-text match only after Diacritic_Folding.
  textFolded,

  /// Spelling suggestion within edit distance 2 of the query (Requirement 5.3).
  /// Only produced when no headword matches the query exactly. [SearchResult.score]
  /// holds the edit distance.
  fuzzy,
}

/// A structured search hit (Requirement 5.9). Contains no database types.
final class SearchResult {
  const SearchResult({
    required this.entityType,
    required this.matchedField,
    required this.matchKind,
    required this.stableId,
    required this.lexemeId,
    required this.headword,
    required this.gloss,
    required this.languageCode,
    this.score = 0,
  });

  final SearchEntityType entityType;
  final MatchedField matchedField;
  final MatchKind matchKind;

  /// Stable_Identifier of the matched entity (a Lexeme or a WordSense).
  final StableId stableId;

  /// Stable_Identifier of the owning Lexeme (equals [stableId] for lexemes).
  final StableId lexemeId;

  final String headword;

  /// Short gloss: first definition for headword matches, the translation text
  /// for translation matches, the matched definition for definition matches.
  final String gloss;

  /// Language of the headword.
  final LanguageCode languageCode;

  /// Full-text relevance, lower is better (`bm25`); 0 for non-FTS matches.
  final double score;

  @override
  String toString() =>
      'SearchResult($entityType, $matchedField, $matchKind, $stableId, $headword)';
}
