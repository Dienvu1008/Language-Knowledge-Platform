import 'dart:io';
import 'dart:typed_data';

import 'package:ai_engine/ai_engine.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:lexicon_search/lexicon_search.dart';
import 'package:speech_engine/speech_engine.dart';

import 'attribution.dart';
import 'capability.dart';
import 'pack_audio_provider.dart';
import 'sdk_knowledge.dart';
import 'sdk_learning.dart';
import 'sdk_user_dictionary.dart';

/// Single entry point of the platform (Requirement 16.1). Create it with
/// [LexiconSdkBuilder].
///
/// Every operation returns a [Result] and never throws. A capability with no
/// registered provider reports [CapabilityStatus.unavailable] and its
/// operations return [CapabilityUnavailableError]; other capabilities are
/// unaffected (Requirements 10.6, 16.3, 14.8). The public API uses
/// `lexicon_core` types and platform value types only: no Drift types, SQL,
/// table names, or file layout (Requirement 16.2).
final class LexiconSdk {
  LexiconSdk._({
    required SearchEngine? search,
    required LookupEngine? lookup,
    required RepositorySet? repositories,
    required LearningEngine? learning,
    required TtsService? tts,
    required AsrService? asr,
    required PronunciationAssessor? pronunciation,
    required AiEngine? ai,
    required ConsentStore? consent,
    required LkpLogger logger,
    required List<Future<void> Function()> closers,
    required List<PackInfo> packs,
    required UserDictionaryStore? userDictionaryStore,
    required Future<void> Function(LanguageCode)? onMultiwordChange,
    TranslationsWithTarget? withTarget,
    Future<List<AudioClip>> Function(StableId lexemeId)? audioClips,
    Future<List<Illustration>> Function(StableId lexemeId)? illustrations,
    Future<List<DataSource>> Function()? dataSources,
    List<BundledPackProblem> packProblems = const [],
  })  : packs = List.unmodifiable(packs),
        packProblems = List.unmodifiable(packProblems),
        _dataSources = dataSources,
        userDictionary = SdkUserDictionary(userDictionaryStore, logger,
            onMultiwordChange: onMultiwordChange),
        _hasUserDictionary = userDictionaryStore != null,
        installedLanguages =
            Set.unmodifiable({for (final p in packs) ...p.languages}),
        _search = search,
        _lookup = lookup,
        _repositories = repositories,
        _tts = tts,
        _asr = asr,
        _pronunciation = pronunciation,
        _ai = ai,
        _consent = consent,
        _logger = logger,
        _closers = closers,
        knowledge = SdkKnowledge(repositories, logger,
            withTarget: withTarget,
            audioClips: audioClips,
            illustrations: illustrations),
        learning = SdkLearning(learning, logger),
        _hasLearning = learning != null;

  final SearchEngine? _search;
  final LookupEngine? _lookup;
  final RepositorySet? _repositories;
  final TtsService? _tts;
  final AsrService? _asr;
  final PronunciationAssessor? _pronunciation;
  final AiEngine? _ai;
  final ConsentStore? _consent;
  final LkpLogger _logger;
  final List<Future<void> Function()> _closers;
  final bool _hasLearning;
  final bool _hasUserDictionary;

  /// The private user dictionary: entries, senses, translations and
  /// examples the user writes, stored in the User_Database and returned
  /// with the packs by [knowledge], [search] and lookup (user-dictionary).
  final SdkUserDictionary userDictionary;

  /// Dictionary records as `lexicon_core` entities.
  final SdkKnowledge knowledge;

  /// The packs opened by [LexiconSdkBuilder.openPacks] or
  /// [LexiconSdkBuilder.openFiles], in pack order. A single release file
  /// without `pack_info` is the pack `legacy`. Empty when no
  /// Knowledge_Database was opened (language-packs Requirement 4.5).
  final List<PackInfo> packs;

  /// Lexeme languages of [packs].
  final Set<LanguageCode> installedLanguages;

  /// Bundled packs left out by [LexiconSdkBuilder.openBundledPacks]
  /// because they, or a pack they need, are missing or damaged
  /// (release-readiness R5). Empty otherwise. An app shows them, for
  /// example "German is not available; reinstall the app".
  final List<BundledPackProblem> packProblems;

  /// Saved vocabulary, flashcards, history and backup.
  final SdkLearning learning;

  /// Whether [capability] is usable now (Requirement 16.3).
  CapabilityStatus capability(SdkCapability capability) {
    final registered = switch (capability) {
      SdkCapability.search => _search != null,
      SdkCapability.lookup => _lookup != null,
      SdkCapability.tts => _tts != null,
      SdkCapability.asr => _asr != null,
      SdkCapability.pronunciation => _pronunciation != null,
      SdkCapability.learning => _hasLearning,
      SdkCapability.ai => _ai != null,
      SdkCapability.userDictionary => _hasUserDictionary,
    };
    return registered
        ? CapabilityStatus.available
        : CapabilityStatus.unavailable;
  }

  /// Every capability with its current status.
  Map<SdkCapability, CapabilityStatus> get capabilities =>
      {for (final c in SdkCapability.values) c: capability(c)};

  // --- Search -------------------------------------------------------------

  Future<Result<List<SearchResult>, LkpError>> search(
    String query, {
    LanguageCode? sourceLanguage,
    LanguageCode? targetLanguage,
    int limit = 20,
  }) {
    final s = _search;
    if (s == null) return Future.value(unavailable(SdkCapability.search));
    return guardValue(
        _logger,
        SdkCapability.search,
        () => s.search(query,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
            limit: limit));
  }

  Future<Result<List<String>, LkpError>> autocomplete(String prefix,
      {LanguageCode? sourceLanguage, int limit = 10}) {
    final s = _search;
    if (s == null) return Future.value(unavailable(SdkCapability.search));
    return guardValue(
        _logger,
        SdkCapability.search,
        () => s.autocomplete(prefix,
            sourceLanguage: sourceLanguage, limit: limit));
  }

  // --- Lookup -------------------------------------------------------------

  Future<Result<List<Token>, LkpError>> tokenize(
      String text, LanguageCode sourceLanguage) {
    final l = _lookup;
    if (l == null) return Future.value(unavailable(SdkCapability.lookup));
    return guardValue(_logger, SdkCapability.lookup,
        () async => l.tokenize(text, sourceLanguage));
  }

  Future<Result<LookupResult, LkpError>> lookupToken(
    Token token,
    String surroundingText,
    LanguageCode sourceLanguage,
    LookupContext context,
  ) {
    final l = _lookup;
    if (l == null) return Future.value(unavailable(SdkCapability.lookup));
    return guardValue(_logger, SdkCapability.lookup,
        () => l.lookupToken(token, surroundingText, sourceLanguage, context));
  }

  // --- Speech -------------------------------------------------------------

  Future<Result<SpeechResult, LkpError>> speak(
      String text, LanguageCode language,
      {String? voiceId, double? rate}) {
    final t = _tts;
    if (t == null) return Future.value(unavailable(SdkCapability.tts));
    return guardResult(_logger, SdkCapability.tts,
        () => t.speak(text, language, voiceId: voiceId, rate: rate));
  }

  Future<Result<List<Voice>, LkpError>> listVoices(LanguageCode language) {
    final t = _tts;
    if (t == null) return Future.value(unavailable(SdkCapability.tts));
    return guardValue(_logger, SdkCapability.tts, () => t.listVoices(language));
  }

  Future<Result<Set<LanguageCode>, LkpError>> supportedAsrLanguages() {
    final a = _asr;
    if (a == null) return Future.value(unavailable(SdkCapability.asr));
    return guardValue(_logger, SdkCapability.asr, a.supportedLanguages);
  }

  Future<Result<void, LkpError>> selectAsrLanguage(LanguageCode language) =>
      _asrCall((a) => a.selectLanguage(language));

  Future<Result<void, LkpError>> startMicrophoneInput() =>
      _asrCall((a) => a.startMicrophoneInput());

  Future<Result<void, LkpError>> stopMicrophoneInput() {
    final a = _asr;
    if (a == null) return Future.value(unavailable(SdkCapability.asr));
    return guardValue<void>(_logger, SdkCapability.asr, a.stopMicrophoneInput);
  }

  Future<Result<TranscriptionResult, LkpError>> recognizeWord() =>
      _asrCall((a) => a.recognizeWord());

  Future<Result<TranscriptionResult, LkpError>> transcribeSentence() =>
      _asrCall((a) => a.transcribeSentence());

  Future<Result<T, LkpError>> _asrCall<T>(
      Future<Result<T, LkpError>> Function(AsrService a) op) {
    final a = _asr;
    if (a == null) return Future.value(unavailable<T>(SdkCapability.asr));
    return guardResult<T>(_logger, SdkCapability.asr, () => op(a));
  }

  /// Unavailable unless a [PronunciationAssessor] is registered
  /// (Requirements 10.6, 10.7).
  Future<Result<PronunciationAssessment, LkpError>> assessPronunciation({
    required Uint8List audio,
    required String referenceText,
    required LanguageCode languageCode,
  }) {
    final p = _pronunciation;
    if (p == null) {
      return Future.value(unavailable(SdkCapability.pronunciation));
    }
    return guardResult(
        _logger,
        SdkCapability.pronunciation,
        () => p.assess(
            audio: audio,
            referenceText: referenceText,
            languageCode: languageCode));
  }

  // --- AI -----------------------------------------------------------------

  /// Generates AI content. The result is an [AiContent], never a lexicon_core
  /// entity (Requirement 14.7); pair it with [aiAttribution] for display.
  /// Unavailable when no AI provider is registered (Requirement 14.8).
  Future<Result<AiContent, LkpError>> generateAi(AiRequest request,
      {required JsonSchema outputSchema}) {
    final a = _ai;
    if (a == null) return Future.value(unavailable(SdkCapability.ai));
    return guardResult(_logger, SdkCapability.ai,
        () => a.generate(request, outputSchema: outputSchema));
  }

  /// Attribution for AI content: a different type from [RecordAttribution].
  AiAttribution aiAttribution(AiContent content) => AiAttribution.of(content);

  // --- Attribution --------------------------------------------------------

  /// Attribution of the record stored under [sourceRecordId]. Works for any
  /// entity (lexeme, sense, translation, example...) via its `sourceRecordId`.
  Future<Result<RecordAttribution, LkpError>> attributionForSourceRecord(
          StableId sourceRecordId,
          {List<MediaAsset> media = const []}) =>
      _attribution(sourceRecordId, media);

  Future<Result<RecordAttribution, LkpError>> attributionForLexeme(
          Lexeme lexeme) =>
      _attribution(lexeme.sourceRecordId, lexeme.media);

  Future<Result<RecordAttribution, LkpError>> attributionForSense(
          WordSense sense) =>
      _attribution(sense.sourceRecordId, sense.media);

  Future<Result<RecordAttribution, LkpError>> _attribution(
      StableId sourceRecordId, List<MediaAsset> media) {
    final r = _repositories;
    if (r == null) return Future.value(unavailable(SdkCapability.lookup));
    return guardResult(_logger, SdkCapability.lookup, () async {
      final source = await r.lexemes.getSourceRecord(sourceRecordId);
      if (source == null) {
        return const Failure<RecordAttribution, LkpError>(
            NotFoundError('Source record not found.'));
      }
      return Success<RecordAttribution, LkpError>(
          RecordAttribution.fromSource(source, media: media));
    });
  }

  final Future<List<DataSource>> Function()? _dataSources;

  /// The sources of every open pack, merged, with their licenses, credits
  /// and the Pack_Ids that hold them (release-readiness R3): what an app's
  /// credits screen lists. Empty without packs. The license texts an app
  /// must ship in full are in `package:lexicon_sdk/licenses.dart`.
  Future<Result<List<DataSource>, LkpError>> dataSources() {
    final d = _dataSources;
    if (d == null) return Future.value(const Success([]));
    return guardValue(_logger, SdkCapability.lookup, d);
  }

  // --- Consent ------------------------------------------------------------

  Future<Result<bool, LkpError>> hasConsent(String providerName) {
    final c = _consent;
    if (c == null) return Future.value(unavailable(SdkCapability.ai));
    return guardValue(
        _logger, SdkCapability.ai, () => c.hasConsent(providerName));
  }

  Future<Result<void, LkpError>> grantConsent(String providerName,
      {DateTime? at}) {
    final c = _consent;
    if (c == null) return Future.value(unavailable(SdkCapability.ai));
    return guardValue<void>(_logger, SdkCapability.ai,
        () => c.grant(providerName, at ?? DateTime.now().toUtc()));
  }

  Future<Result<void, LkpError>> withdrawConsent(String providerName,
      {DateTime? at}) {
    final c = _consent;
    if (c == null) return Future.value(unavailable(SdkCapability.ai));
    return guardValue<void>(_logger, SdkCapability.ai,
        () => c.withdraw(providerName, at ?? DateTime.now().toUtc()));
  }

  /// Closes databases opened by [LexiconSdkBuilder.openFiles].
  Future<Result<void, LkpError>> close() async {
    try {
      for (final c in _closers) {
        await c();
      }
      _closers.clear();
      return const Success(null);
    } catch (e) {
      return Failure(
          DatabaseOpenError('Could not close databases (${e.runtimeType}).'));
    }
  }
}

/// Adapts the speech [ConsentStore] to the AI engine's [AiConsentGate].
final class _ConsentGate implements AiConsentGate {
  _ConsentGate(this._store);
  final ConsentStore _store;
  @override
  Future<bool> hasConsent(String providerName) =>
      _store.hasConsent(providerName);
}

/// Composes registered capabilities into a [LexiconSdk].
///
/// Register capabilities individually, or call [openFiles] to open the
/// Knowledge_Database and User_Database from paths and wire search, lookup,
/// learning and consent over them. AI and pronunciation are optional.
final class LexiconSdkBuilder {
  LkpLogger _logger = const NoopLogger();
  SearchEngine? _search;
  LookupEngine? _lookup;
  RepositorySet? _repositories;
  LearningEngine? _learning;
  TtsService? _tts;
  AsrService? _asr;
  PronunciationAssessor? _pronunciation;
  AiEngine? _ai;
  AiProviderAdapter? _aiProvider;
  ConsentStore? _consent;
  LanguageStrategyRegistry? _strategies;
  DateTime Function()? _clock;
  SrsAlgorithmChoice _srsChoice = SrsAlgorithmChoice.sm2;
  final List<Future<void> Function()> _closers = [];
  List<PackInfo> _packs = const [];
  UserDictionaryStore? _userStore;
  Future<void> Function(LanguageCode)? _refreshMultiword;
  TranslationsWithTarget? _withTarget;

  NativeOsTtsProvider? _nativeTts;
  List<LocalAudioAssetProvider> _localAssets = const [];
  List<TtsProvider> _optionalTts = const [];

  // Audio packs (pm-2-audio D9).
  Future<void> Function(AudioClip clip)? _audioPlayer;
  Future<List<AudioClip>> Function(StableId lexemeId)? _audioClips;
  Future<List<Lexeme>> Function(String lemma, LanguageCode language)?
      _audioLexemes;
  Set<LanguageCode> _audioLanguages = const {};

  // Media packs (media design M7).
  Future<List<Illustration>> Function(StableId lexemeId)? _illustrations;

  // Credits of the open packs (release-readiness R3).
  Future<List<DataSource>> Function()? _dataSources;

  // Bundled packs left out (release-readiness R5).
  List<BundledPackProblem> _packProblems = const [];

  /// Plays pronunciation recordings of installed audio packs (`<lang>-audio`)
  /// through [play]: with TTS providers registered ([withTtsProviders]),
  /// speaking a Word that has a recording plays it before any other
  /// provider, and a failing [play] falls back to them. The SDK passes the
  /// MP3 bytes; the app owns playback (pm-2-audio D9).
  LexiconSdkBuilder withAudioPlayer(Future<void> Function(AudioClip clip) play) =>
      this.._audioPlayer = play;

  LexiconSdkBuilder withLogger(LkpLogger logger) => this.._logger = logger;
  LexiconSdkBuilder withSearch(SearchEngine search) => this.._search = search;
  LexiconSdkBuilder withLookup(LookupEngine lookup) => this.._lookup = lookup;
  LexiconSdkBuilder withRepositories(RepositorySet repositories) =>
      this.._repositories = repositories;
  LexiconSdkBuilder withLearning(LearningEngine learning) =>
      this.._learning = learning;
  LexiconSdkBuilder withTts(TtsService tts) => this.._tts = tts;
  LexiconSdkBuilder withAsr(AsrService asr) => this.._asr = asr;
  LexiconSdkBuilder withPronunciationAssessor(PronunciationAssessor p) =>
      this.._pronunciation = p;
  LexiconSdkBuilder withAiEngine(AiEngine ai) => this.._ai = ai;
  LexiconSdkBuilder withConsentStore(ConsentStore store) =>
      this.._consent = store;
  LexiconSdkBuilder withLanguageStrategies(LanguageStrategyRegistry r) =>
      this.._strategies = r;
  LexiconSdkBuilder withClock(DateTime Function() clock) =>
      this.._clock = clock;

  /// Chooses the scheduling algorithm for new flashcards in the learning
  /// engine built by [openFiles]. The default is [SrsAlgorithmChoice.sm2].
  /// With [SrsAlgorithmChoice.fsrs], existing SM-2 cards keep being
  /// scheduled with SM-2 (PM-6 Requirement 5).
  LexiconSdkBuilder withSrsAlgorithm(SrsAlgorithmChoice choice) =>
      this.._srsChoice = choice;

  /// Registers an AI provider. [build] wraps it in a [DefaultAiEngine] gated
  /// by the consent store. Without a provider (or engine) AI is unavailable.
  LexiconSdkBuilder withAiProvider(AiProviderAdapter provider) =>
      this.._aiProvider = provider;

  /// Registers TTS providers. [build] composes a [TtsProviderChain] using the
  /// consent store.
  LexiconSdkBuilder withTtsProviders({
    required NativeOsTtsProvider native,
    List<LocalAudioAssetProvider> localAssets = const [],
    List<TtsProvider> optionalProviders = const [],
  }) {
    _nativeTts = native;
    _localAssets = localAssets;
    _optionalTts = optionalProviders;
    return this;
  }

  /// Opens the Knowledge_Database ([knowledgeDatabase], read-only) and the
  /// User_Database ([userDatabase], migrated first) and registers search,
  /// lookup, repositories, learning and consent over them. Components set
  /// explicitly before this call are kept. Returns a failure and closes
  /// anything it opened when a file cannot be opened or migrated.
  ///
  /// Learning needs both databases; with only one given, learning is
  /// unavailable.
  ///
  /// Unless language strategies were set with [withLanguageStrategies], the
  /// English and Vietnamese tokenizers are given every multiword headword of
  /// the Knowledge_Database ([loadMultiwordHeadwords]), so "look up" or
  /// "xe đạp" stay one token. On the 2026.12.08 release that is about 370,000
  /// expressions, read once when opening.
  ///
  /// Same as [openPacks] with `packs: [knowledgeDatabase]`.
  Future<Result<LexiconSdk, LkpError>> openFiles({
    File? knowledgeDatabase,
    File? userDatabase,
    bool loadMultiwordHeadwords = true,
  }) {
    if (knowledgeDatabase != null && !knowledgeDatabase.existsSync()) {
      return Future.value(const Failure(
          DatabaseOpenError('Knowledge_Database file not found.')));
    }
    return _open(
        packFiles: [if (knowledgeDatabase != null) knowledgeDatabase],
        userDatabase: userDatabase,
        loadMultiwordHeadwords: loadMultiwordHeadwords);
  }

  /// Opens the installed language [packs] read-only as one Pack_Set and the
  /// User_Database ([userDatabase], migrated first), and registers search,
  /// lookup, repositories, learning and consent over them, as [openFiles]
  /// does for one file (language-packs Requirement 4).
  ///
  /// Reads resolve across every pack. Search queries each pack and merges
  /// the results ([MultiPackSearchEngine]). Tokenizers and multiword
  /// headwords are registered for the installed languages only; a single
  /// legacy release keeps the English and Vietnamese tokenizers as before.
  ///
  /// Fails with [DatabaseOpenError] when a pack cannot be opened, two packs
  /// share a Pack_Id, a dependency is missing, or a file without
  /// `pack_info` is given with other files. Nothing stays open on failure.
  /// Install, update and remove packs with `PackManager` while the SDK is
  /// closed.
  Future<Result<LexiconSdk, LkpError>> openPacks({
    required List<File> packs,
    File? userDatabase,
    bool loadMultiwordHeadwords = true,
  }) {
    if (packs.isEmpty) {
      return Future.value(
          const Failure(DatabaseOpenError('No pack files given.')));
    }
    return _open(
        packFiles: packs,
        userDatabase: userDatabase,
        loadMultiwordHeadwords: loadMultiwordHeadwords);
  }

  /// Opens the packs shipped with the app in [directory] in place,
  /// read-only, with the User_Database ([userDatabase]), as [openPacks]
  /// does (release-readiness R4, R5). [directory] holds the pack files and
  /// their `catalog.json`; it may be read-only (an iOS or macOS app
  /// bundle, a desktop installation directory, an Android fast-follow
  /// asset pack directory).
  ///
  /// Each file's size and SHA-256 are checked against the catalog once per
  /// [appVersion]; [verificationState] (a small file in a writable
  /// directory of the app) remembers the result, so later starts of the
  /// same version read no pack in full. A missing or damaged pack, and the
  /// packs that need it, are left out and listed in
  /// [LexiconSdk.packProblems]; the others open. Fails with
  /// [DatabaseOpenError] only when `catalog.json` cannot be read or a pack
  /// that passed the check cannot be opened.
  Future<Result<LexiconSdk, LkpError>> openBundledPacks({
    required Directory directory,
    required String appVersion,
    required File verificationState,
    File? userDatabase,
    bool loadMultiwordHeadwords = true,
  }) async {
    final BundledPackCheck check;
    try {
      check = await checkBundledPacks(
          directory: directory,
          appVersion: appVersion,
          stateFile: verificationState);
    } on Object catch (e) {
      return Failure(DatabaseOpenError(
          'Could not read the bundled catalog.json: ${e.runtimeType}'));
    }
    _packProblems = check.problems;
    return _open(
        packFiles: check.usable,
        userDatabase: userDatabase,
        loadMultiwordHeadwords: loadMultiwordHeadwords);
  }

  Future<Result<LexiconSdk, LkpError>> _open({
    required List<File> packFiles,
    required File? userDatabase,
    required bool loadMultiwordHeadwords,
  }) async {
    final opened = <Future<void> Function()>[];
    Future<void> closeOpened() async {
      for (final c in opened) {
        try {
          await c();
        } catch (_) {}
      }
    }

    try {
      KnowledgePackSet? set;
      if (packFiles.isNotEmpty) {
        final r = await KnowledgePackSet.open(packFiles);
        if (r.errorOrNull case final DatabaseOpenError error) {
          return Failure(error);
        }
        set = r.valueOrNull!;
        opened.add(set.close);
      }

      UserDatabase? udb;
      if (userDatabase != null) {
        final r = await UserDatabaseMigrator().open(userDatabase);
        if (r.errorOrNull case final MigrationFailedError error) {
          await closeOpened();
          return Failure(error);
        }
        udb = r.valueOrNull!;
        opened.add(udb.close);
      }

      // The private user dictionary lives in the User_Database; its
      // entries are read in front of the packs (user-dictionary D1).
      final store = udb == null
          ? null
          : UserDictionaryStore(
              db: udb,
              text: const UserTextRules(
                  normalize: normalizeQuery, fold: foldDiacritics),
              hostLexemes: set?.lexemes,
              hostSenses: set?.wordSenses,
              clock: _clock,
            );
      _userStore = store;

      LexemeRepository? readLexemes;
      WordSenseRepository? readSenses;
      if (set != null) {
        _packs = set.packs;
        final layered = store == null
            ? null
            : LayeredRepositories(
                user: store,
                lexemes: set.lexemes,
                wordSenses: set.wordSenses,
                translations: set.translations,
                pronunciations: set.pronunciations,
                examples: set.examples,
                wordRelations: set.wordRelations,
              );
        final lexemes = readLexemes = layered?.lexemes ?? set.lexemes;
        final senses = readSenses = layered?.wordSenses ?? set.wordSenses;
        _repositories ??= RepositorySet(
          lexemes: lexemes,
          wordSenses: senses,
          translations: layered?.translations ?? set.translations,
          pronunciations: layered?.pronunciations ?? set.pronunciations,
          examples: layered?.examples ?? set.examples,
          wordRelations: layered?.wordRelations ?? set.wordRelations,
        );
        final packEngines = [
          for (final p in set.packRepositories)
            KnowledgeSearchEngine(p.database),
        ];
        _search ??= store == null && packEngines.length == 1
            ? packEngines.single
            : MultiPackSearchEngine([
                ...packEngines,
                if (udb != null)
                  UserDictionarySearchEngine(udb,
                      hostSenses: set.wordSenses, hostLexemes: set.lexemes),
              ], languages: [
                for (final p in set.packs) p.languages,
                if (udb != null) null,
              ], preferred: udb == null ? null : packEngines.length);
        if (_strategies == null && _lookup == null) {
          final multiword = <LanguageCode, Set<String>>{};
          final userWords = <LanguageCode, Future<void> Function()>{};
          _strategies = await _strategiesFor(set,
              withHeadwords: loadMultiwordHeadwords,
              user: store,
              packMultiword: multiword,
              userWordRefresh: userWords);
          final registry = _strategies!;
          if (store != null && loadMultiwordHeadwords) {
            _refreshMultiword = (language) => _registerBuiltIn(registry,
                language, multiword[language], store);
          }
          if (store != null && userWords.isNotEmpty) {
            final refresh = _refreshMultiword;
            _refreshMultiword = (language) async {
              if (refresh != null) await refresh(language);
              await userWords[language]?.call();
            };
          }
        }
        _withTarget ??= set.translationsWithTarget;
        // German compounds and separable verbs (german-language D4 to D6):
        // Words are the single-word lemmas of the German packs and the
        // German User_Entries; the latter are read again after a write.
        final compound = <String, CompoundLookupSupport>{};
        final german = LanguageCode('de');
        if (_lookup == null && set.languages.contains(german)) {
          final packWords = await set.singleWordLemmas(german, minLength: 3);
          final userWords = <String>{};
          Future<void> readUserWords() async {
            if (store == null) return;
            final entries = await store.listEntries(languageCode: german);
            userWords
              ..clear()
              ..addAll([
                for (final e in entries)
                  if (!e.lemma.contains(' ')) e.lemma,
              ]);
          }

          await readUserWords();
          compound['de'] = CompoundLookupSupport(
              isWord: (w) => packWords.contains(w) || userWords.contains(w));
          final refresh = _refreshMultiword;
          _refreshMultiword = (language) async {
            if (refresh != null) await refresh(language);
            if (language == german) await readUserWords();
          };
        }
        _lookup ??= DefaultLookupEngine(
          strategies: _strategies ??= _defaultStrategies(),
          lexemes: lexemes,
          senses: senses,
          compoundSupport: compound,
        );
        // Audio packs (pm-2-audio D9): recordings belong to dataset
        // lexemes, so they are found through the packs' own lexemes.
        final packSet = set;
        _audioClips = packSet.audioClips;
        _audioLanguages = {
          for (final l in packSet.languages)
            if (packSet.hasAudio(l)) l,
        };
        _audioLexemes = (lemma, language) =>
            packSet.lexemes.findByLemma(lemma, languageCode: language);
        _illustrations = packSet.illustrations;
        _dataSources = packSet.dataSources;
      }
      if (udb != null) {
        _consent ??= DriftConsentStore(udb);
        if (set != null) {
          _learning ??= DefaultLearningEngine(
            db: udb,
            senses: readSenses!,
            lexemes: readLexemes!,
            srsAlgorithm: switch (_srsChoice) {
              SrsAlgorithmChoice.sm2 => const Sm2Algorithm(),
              SrsAlgorithmChoice.fsrs => SrsDispatcher(
                  defaultAlgorithm: FsrsAlgorithm(),
                  others: const [Sm2Algorithm()]),
            },
            clock: _clock,
          );
        }
      }
      _closers.addAll(opened);
      return Success(build());
    } catch (e) {
      await closeOpened();
      return Failure(DatabaseOpenError(
          'Could not open the databases (${e.runtimeType}).'));
    }
  }

  /// Built-in strategies, with [withHeadwords] given the Pack_Set's
  /// multiword headwords normalized the way the tokenizers normalize text.
  /// A Pack_Set registers the strategies of its installed languages only
  /// (language-packs Requirement 4.5); a single legacy release registers
  /// English and Vietnamese, as before.
  ///
  /// With [user], multiword User_Entries are added to the headwords, and
  /// [packMultiword] receives the pack headwords per language so that
  /// [_registerBuiltIn] can rebuild a tokenizer after a write (D7).
  static Future<LanguageStrategyRegistry> _strategiesFor(KnowledgePackSet set,
      {required bool withHeadwords,
      UserDictionaryStore? user,
      Map<LanguageCode, Set<String>>? packMultiword,
      Map<LanguageCode, Future<void> Function()>? userWordRefresh}) async {
    final legacy = set.packs.length == 1 && set.packs.single.isLegacy;
    bool wanted(String tag) =>
        legacy || set.languages.contains(LanguageCode(tag));
    final registry = LanguageStrategyRegistry();
    // Chinese (chinese-language D5, D6): Words and Zipf values from the
    // packs' word_frequency tables (the lemmas, without values, for an
    // older pack), plus the User_Entries at the default Zipf value.
    final chinese = LanguageCode('zh');
    if (set.languages.contains(chinese)) {
      var packWords = await set.wordFrequencies(chinese);
      if (packWords.isEmpty) {
        packWords = {
          for (final l in await set.singleWordLemmas(chinese)) l: null,
        };
      }
      final userWords = <String>{};
      Future<void> readUserWords() async {
        if (user == null) return;
        userWords
          ..clear()
          ..addAll([
            for (final e in await user.listEntries(languageCode: chinese))
              e.lemma.trim(),
          ]);
      }

      await readUserWords();
      userWordRefresh?[chinese] = readUserWords;
      registry.register(
          chinese,
          ChineseStrategy(ChineseSegmenter(
              isWord: (w) => packWords.containsKey(w) || userWords.contains(w),
              zipf: (w) => packWords[w])));
    }
    for (final tag in ['en', 'vi', 'de']) {
      if (!wanted(tag)) continue;
      final language = LanguageCode(tag);
      Set<String>? headwords;
      if (withHeadwords) {
        final strategy = _builtIn(language, null)!;
        headwords = {
          for (final l in await set.multiwordLemmas(language,
              maxWords: _maxWords(strategy)))
            strategy.normalize(l),
        };
        packMultiword?[language] = headwords;
      }
      if (user != null && headwords != null) {
        await _registerBuiltIn(registry, language, headwords, user);
      } else {
        registry.register(
            language,
            _builtIn(language,
                headwords == null ? null : multiwordLookupFromSet(headwords))!);
      }
    }
    return registry;
  }

  /// The built-in strategy of [language] (English or Vietnamese), or null.
  static LanguageStrategy? _builtIn(
          LanguageCode language, MultiwordLookup? lookup) =>
      switch (language.tag) {
        'en' => EnglishStrategy(lookup: lookup),
        'vi' => VietnameseStrategy(lookup: lookup),
        'de' => GermanStrategy(lookup: lookup),
        _ => null,
      };

  static int _maxWords(LanguageStrategy s) => switch (s) {
        final EnglishStrategy e => e.maxWords,
        final VietnameseStrategy v => v.maxWords,
        final GermanStrategy g => g.maxWords,
        _ => 1,
      };

  /// Registers the built-in tokenizer of [language] again with the pack
  /// headwords and the multiword User_Entries of that language (D7). Does
  /// nothing for languages without a built-in multiword tokenizer.
  static Future<void> _registerBuiltIn(LanguageStrategyRegistry registry,
      LanguageCode language, Set<String>? packHeadwords,
      UserDictionaryStore user) async {
    final plain = _builtIn(language, null);
    if (plain == null || packHeadwords == null) return;
    final max = _maxWords(plain);
    final mine = {
      for (final e in await user.listEntries(languageCode: language))
        if (e.lemma.contains(' ') &&
            ' '.allMatches(e.lemma.trim()).length < max)
          plain.normalize(e.lemma),
    };
    registry.register(
        language,
        _builtIn(language,
            multiwordLookupFromSet({...packHeadwords, ...mine}))!);
  }

  static LanguageStrategyRegistry _defaultStrategies() {
    final registry = LanguageStrategyRegistry();
    registerBuiltInStrategies(registry);
    return registry;
  }

  /// Composes the registered capabilities. Unregistered ones are unavailable.
  LexiconSdk build() {
    final consent = _consent ?? InMemoryConsentStore();

    final player = _audioPlayer;
    final clips = _audioClips;
    final findLexemes = _audioLexemes;
    final packAudio = player != null &&
            clips != null &&
            findLexemes != null &&
            _audioLanguages.isNotEmpty
        ? PackAudioProvider(
            findLexemes: findLexemes,
            clipsOf: clips,
            languages: _audioLanguages,
            play: player)
        : null;
    final tts = _tts ??
        (_nativeTts == null
            ? null
            : TtsProviderChain(
                native: _nativeTts!,
                consentStore: consent,
                localAssets: [
                  if (packAudio != null) packAudio,
                  ..._localAssets,
                ],
                optionalProviders: _optionalTts,
              ));
    final ai = _ai ??
        (_aiProvider == null
            ? null
            : DefaultAiEngine(
                provider: _aiProvider!,
                consentGate: _ConsentGate(consent),
              ));

    return LexiconSdk._(
      search: _search,
      lookup: _lookup,
      repositories: _repositories,
      learning: _learning,
      tts: tts,
      asr: _asr,
      pronunciation: _pronunciation,
      ai: ai,
      consent: consent,
      logger: _logger,
      closers: List.of(_closers),
      packs: _packs,
      userDictionaryStore: _userStore,
      onMultiwordChange: _refreshMultiword,
      withTarget: _withTarget,
      audioClips: clips,
      illustrations: _illustrations,
      dataSources: _dataSources,
      packProblems: _packProblems,
    );
  }
}

/// Scheduling algorithm for new flashcards (PM-6).
enum SrsAlgorithmChoice {
  /// SM-2, the MVP algorithm and the default.
  sm2,

  /// FSRS-6 with default parameters. Existing SM-2 cards stay on SM-2.
  fsrs,
}
