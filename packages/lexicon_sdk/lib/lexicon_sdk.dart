/// lexicon_sdk package entry point: the only package a Consuming_App needs.
///
/// Re-exports the `lexicon_core` types and the platform value types that
/// appear in the SDK's signatures. No Drift type is exported.
library;

export 'package:ai_engine/ai_engine.dart'
    show
        AiContent,
        AiRequest,
        AiProviderAdapter,
        AiResponse,
        AiEngine,
        JsonSchema;
export 'package:learning_engine/learning_engine.dart'
    show
        SavedVocabularyItem,
        Collection,
        Flashcard,
        ReviewSession,
        ReviewSessionState,
        ReviewOutcome,
        ReviewRating,
        FsrsAlgorithm,
        FsrsGrade,
        fsrsGradeOf,
        reviewRatingOf,
        LookupHistoryEntry,
        HistoryLookupContext,
        LearningEngine;
export 'package:lexicon_core/lexicon_core.dart';
export 'package:lexicon_data/lexicon_data.dart'
    show
        PackInfo,
        PackTier,
        PackCatalog,
        CatalogEntry,
        PackPlan,
        PackManager,
        InstallReport,
        OrphanResolution,
        TranslationEntry,
        BundledPackIssue,
        BundledPackProblem;
export 'package:lexicon_interactive_text/lexicon_interactive_text.dart'
    show
        Token,
        LookupContext,
        LookupContextKind,
        LookupResult,
        LookupCandidate,
        LookupMatchKind,
        LookupEngine,
        LookupEntry,
        LookupSession,
        LookupSessionController,
        OpenFullPageIntent,
        CompoundSplit;
export 'package:lexicon_search/lexicon_search.dart'
    show SearchResult, SearchEntityType, MatchedField, MatchKind, SearchEngine;
export 'package:speech_engine/speech_engine.dart'
    show
        AsrService,
        TtsService,
        TtsProvider,
        NativeOsTtsProvider,
        LocalAudioAssetProvider,
        PronunciationAssessor,
        PronunciationAssessment,
        TranscriptionResult,
        SpeechResult,
        TtsSource,
        Voice,
        ConsentStore,
        ConsentRecord,
        InMemoryConsentStore;

export 'src/attribution.dart';
export 'src/capability.dart' show SdkCapability, CapabilityStatus;
export 'src/lexicon_sdk.dart'
    show LexiconSdk, LexiconSdkBuilder, SrsAlgorithmChoice;
export 'src/sdk_knowledge.dart' show RepositorySet, SdkKnowledge;
export 'src/sdk_learning.dart' show SdkLearning;
export 'src/sdk_user_dictionary.dart' show SdkUserDictionary;
