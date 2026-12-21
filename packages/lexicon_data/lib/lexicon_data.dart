/// lexicon_data package entry point.
library;

export 'package:drift/drift.dart'
    show Value, OrderingTerm, BooleanExpressionOperators, ComparableExpr;
export 'src/install/knowledge_database_installer.dart'
    show KnowledgeDatabaseInstaller, InstallReport;
export 'src/install/orphan_resolver.dart' show OrphanResolver, OrphanResolution;
export 'src/knowledge/knowledge_database.dart' show KnowledgeDatabase;
export 'src/knowledge/knowledge_repositories.dart' show KnowledgeRepositories;
export 'src/pack/bundled_packs.dart'
    show
        BundledPackCheck,
        BundledPackIssue,
        BundledPackProblem,
        checkBundledPacks;
export 'src/pack/knowledge_pack_set.dart' show KnowledgePackSet;
export 'src/pack/pack_catalog.dart' show PackCatalog, CatalogEntry, PackPlan;
export 'src/pack/pack_info.dart' show PackInfo, PackTier;
export 'src/pack/pack_manager.dart' show PackManager;
export 'src/pack/pivot_translations.dart'
    show PivotTranslations, TranslationEntry, TranslationsWithTarget;
export 'src/user/drift_consent_store.dart' show DriftConsentStore;
export 'src/user/layered_repositories.dart' show LayeredRepositories;
export 'src/user/user_database.dart'
    show
        UserDatabase,
        SavedVocabularyItemsCompanion,
        CollectionsCompanion,
        CollectionMembershipsCompanion,
        TagsCompanion,
        NotesCompanion,
        FlashcardsCompanion,
        ReviewHistoryCompanion,
        ReviewSessionsCompanion,
        LookupHistoryEntriesCompanion,
        UserPreferencesCompanion;
export 'src/user/user_database_migrator.dart'
    show UserDatabaseMigrator, UserMigrationStep, userMigrationSteps;
export 'src/user/user_dictionary_store.dart'
    show UserDictionaryStore, UserTextRules, UserContentLimits;
