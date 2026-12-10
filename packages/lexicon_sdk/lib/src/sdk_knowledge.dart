import 'package:lexicon_core/lexicon_core.dart';

import 'capability.dart';

/// The `lexicon_core` repository interfaces the SDK reads from. Supplied by
/// the builder; contains no storage types.
final class RepositorySet {
  const RepositorySet({
    required this.lexemes,
    required this.wordSenses,
    required this.translations,
    required this.pronunciations,
    required this.examples,
    required this.wordRelations,
  });

  final LexemeRepository lexemes;
  final WordSenseRepository wordSenses;
  final TranslationRepository translations;
  final PronunciationRepository pronunciations;
  final ExampleRepository examples;
  final WordRelationRepository wordRelations;
}

/// Read access to the dictionary records, as `lexicon_core` entities. Results
/// are `Result` values; storage exceptions are converted at this boundary.
/// Uses the [SdkCapability.lookup] capability for availability.
final class SdkKnowledge {
  SdkKnowledge(this._repos, this._logger);

  final RepositorySet? _repos;
  final LkpLogger _logger;

  static const _cap = SdkCapability.lookup;

  Future<Result<T, LkpError>> _v<T>(Future<T> Function(RepositorySet r) op) {
    final r = _repos;
    if (r == null) return Future.value(unavailable<T>(_cap));
    return guardValue<T>(_logger, _cap, () => op(r));
  }

  /// [NotFoundError] when no Lexeme has [id].
  Future<Result<Lexeme, LkpError>> getLexeme(StableId id) {
    final r = _repos;
    if (r == null) return Future.value(unavailable<Lexeme>(_cap));
    return guardResult<Lexeme>(_logger, _cap, () async {
      final v = await r.lexemes.getById(id);
      return v == null
          ? const Failure<Lexeme, LkpError>(NotFoundError('Lexeme not found.'))
          : Success<Lexeme, LkpError>(v);
    });
  }

  Future<Result<List<Lexeme>, LkpError>> findLexemesByLemma(String lemma,
          {LanguageCode? languageCode}) =>
      _v((r) => r.lexemes.findByLemma(lemma, languageCode: languageCode));

  Future<Result<List<LexemeForm>, LkpError>> getForms(StableId lexemeId) =>
      _v((r) => r.lexemes.getForms(lexemeId));

  /// [NotFoundError] when no WordSense has [id].
  Future<Result<WordSense, LkpError>> getWordSense(StableId id) {
    final r = _repos;
    if (r == null) return Future.value(unavailable<WordSense>(_cap));
    return guardResult<WordSense>(_logger, _cap, () async {
      final v = await r.wordSenses.getById(id);
      return v == null
          ? const Failure<WordSense, LkpError>(
              NotFoundError('Word sense not found.'))
          : Success<WordSense, LkpError>(v);
    });
  }

  Future<Result<List<WordSense>, LkpError>> getSenses(StableId lexemeId) =>
      _v((r) => r.wordSenses.getByLexeme(lexemeId));

  Future<Result<List<Translation>, LkpError>> getTranslationsOfSense(
          StableId wordSenseId) =>
      _v((r) => r.translations.getByWordSense(wordSenseId));

  Future<Result<List<Translation>, LkpError>> getTranslationsOfLexeme(
          StableId lexemeId) =>
      _v((r) => r.translations.getByLexeme(lexemeId));

  Future<Result<List<Pronunciation>, LkpError>> getPronunciations(
          StableId lexemeId) =>
      _v((r) => r.pronunciations.getByLexeme(lexemeId));

  Future<Result<List<ExampleSentence>, LkpError>> getExamplesOfSense(
          StableId wordSenseId) =>
      _v((r) => r.examples.getByWordSense(wordSenseId));

  /// Examples of a lexeme: its own examples, then corpus sentences linked to
  /// it (e.g. Tatoeba) in link rank order (PM-1). Examples with a
  /// `wordSenseId` are also returned by [getExamplesOfSense].
  Future<Result<List<ExampleSentence>, LkpError>> getExamplesOfLexeme(
          StableId lexemeId) =>
      _v((r) => r.examples.getByLexeme(lexemeId));

  /// Translations of an example sentence, each with its own language and
  /// source record (use `LexiconSdk.attributionForSourceRecord` for their
  /// credit). Empty for releases without sentence translations (PM-1).
  Future<Result<List<ExampleSentence>, LkpError>> getTranslationsOfExample(
          StableId exampleId) =>
      _v((r) => r.examples.getTranslations(exampleId));

  Future<Result<List<WordRelation>, LkpError>> getRelations(StableId lexemeId,
          {WordRelationType? type}) =>
      _v((r) => r.wordRelations.getFromLexeme(lexemeId, type: type));
}
