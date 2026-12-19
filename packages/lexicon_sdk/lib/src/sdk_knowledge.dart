import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart'
    show PivotTranslations, TranslationEntry, TranslationsWithTarget;
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart'
    show defaultStopWords;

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
  SdkKnowledge(this._repos, this._logger,
      {TranslationsWithTarget? withTarget,
      Future<List<AudioClip>> Function(StableId lexemeId)? audioClips,
      Future<List<Illustration>> Function(StableId lexemeId)? illustrations})
      : _withTarget = withTarget,
        _audioClips = audioClips,
        _illustrations = illustrations;

  final RepositorySet? _repos;
  final LkpLogger _logger;
  final Future<List<AudioClip>> Function(StableId lexemeId)? _audioClips;
  final Future<List<Illustration>> Function(StableId lexemeId)?
      _illustrations;

  /// The pictures of [lexemeId] in the installed media packs, by rank, with
  /// their bytes, media type and credit (media design M7); empty without a
  /// media pack. The app draws them (for example SVG with `flutter_svg`).
  Future<Result<List<Illustration>, LkpError>> getIllustrations(
      StableId lexemeId) {
    final r = _repos;
    if (r == null) return Future.value(unavailable<List<Illustration>>(_cap));
    final pictures = _illustrations;
    if (pictures == null) return Future.value(const Success([]));
    return guardValue<List<Illustration>>(
        _logger, _cap, () => pictures(lexemeId));
  }

  /// The pronunciation recordings of [lexemeId] in the installed audio
  /// packs, with their credit (pm-2-audio D9); empty without an audio pack.
  Future<Result<List<AudioClip>, LkpError>> getAudioClips(StableId lexemeId) {
    final r = _repos;
    if (r == null) return Future.value(unavailable<List<AudioClip>>(_cap));
    final clips = _audioClips;
    if (clips == null) return Future.value(const Success([]));
    return guardValue<List<AudioClip>>(_logger, _cap, () => clips(lexemeId));
  }

  /// Reverse translation reads of the Pack_Set, for indirect translations;
  /// null without one (then none are returned).
  final TranslationsWithTarget? _withTarget;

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

  /// Translations of the Lexeme [lexemeId], or of its sense [senseId],
  /// grouped by language in the order of [languages] (an app's
  /// Display_Languages, e.g. `[vi, en]`); without [languages], every
  /// language of the direct translations in tag order (german-language D9).
  ///
  /// With [includeIndirect], a requested language with no direct
  /// translation gets Indirect_Translations through English when the
  /// English pack is installed: [TranslationEntry.isIndirect] is true and
  /// [TranslationEntry.viaSense] names the English sense (D7, D8). They are
  /// computed now and never stored. [NotFoundError] when no Lexeme has
  /// [lexemeId].
  Future<Result<List<TranslationEntry>, LkpError>> getTranslationsByLanguage(
    StableId lexemeId, {
    StableId? senseId,
    List<LanguageCode>? languages,
    bool includeIndirect = true,
  }) {
    final r = _repos;
    if (r == null) {
      return Future.value(unavailable<List<TranslationEntry>>(_cap));
    }
    return guardResult<List<TranslationEntry>>(_logger, _cap, () async {
      final lexeme = await r.lexemes.getById(lexemeId);
      if (lexeme == null) {
        return const Failure<List<TranslationEntry>, LkpError>(
            NotFoundError('Lexeme not found.'));
      }
      final withTarget = _withTarget;
      final pivot = PivotTranslations(
        withTarget: withTarget ??
            (text, language, {required sourceLanguage}) async => const [],
        lexemes: r.lexemes,
        senses: r.wordSenses,
        translations: r.translations,
        stopWords: defaultStopWords['en'] ?? const {},
      );
      return Success<List<TranslationEntry>, LkpError>(
          await pivot.translationsOf(lexeme,
              senseId: senseId,
              languages: languages,
              includeIndirect: includeIndirect && withTarget != null));
    });
  }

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
