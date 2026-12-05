# Package Architecture

## Dependency graph
Arrows point from a package to its dependency. `lexicon_core` depends on no other Platform package, and no arrow points back down the graph.

```mermaid
graph TD
    subgraph "Consuming Apps (not part of Platform)"
        DictApp[Dictionary App]
        LearnApp[Language Learning App]
        LifeFlow[LifeFlow Language Package]
    end
    SDK[lexicon_sdk]
    RefClient[reference_client]
    LexiconData[lexicon_data]
    LexiconSearch[lexicon_search]
    LookupEngine[lexicon_interactive_text]
    LearningEngine[learning_engine]
    SpeechEngine[speech_engine]
    AIEngine[ai_engine]
    ImportPipeline[import_pipeline]
    LexiconCore[lexicon_core]

    DictApp --> SDK
    LearnApp --> SDK
    LifeFlow --> SDK
    RefClient --> SDK
    SDK --> LexiconData
    SDK --> LexiconSearch
    SDK --> LookupEngine
    SDK --> LearningEngine
    SDK --> SpeechEngine
    SDK --> AIEngine
    LexiconData --> LexiconCore
    LexiconData --> SpeechEngine
    LexiconSearch --> LexiconCore
    LexiconSearch --> LexiconData
    LookupEngine --> LexiconCore
    LookupEngine --> LexiconSearch
    LearningEngine --> LexiconCore
    LearningEngine --> LexiconData
    AIEngine --> LexiconCore
    ImportPipeline --> LexiconCore
    ImportPipeline --> LexiconData
    SpeechEngine --> LexiconCore
```

## Packages and public interfaces

| Package | Depends on | Public interface |
|---|---|---|
| `lexicon_core` | none | Entities, `LanguageCode`, `StableId`, repository interfaces, `LanguageStrategy`, `LanguageStrategyRegistry` |
| `lexicon_data` | core, speech | Drift databases (internal), repository implementations, `KnowledgeDatabaseInstaller`, `UserDatabaseMigrator`, `OrphanResolver`, `ConsentStore` implementation |
| `lexicon_search` | core, data | `SearchEngine` (`search`, `autocomplete`), `SearchResult` |
| `lexicon_interactive_text` | core, search | `LookupEngine`, `Token`, `LookupResult`, `LookupContext`, `LookupSession` |
| `speech_engine` | core | `TtsService`, `AsrService`, `PronunciationAssessor`, `ConsentStore`, `chooseAsrProvider` |
| `learning_engine` | core, data | `LearningEngine`, `SrsAlgorithm`, `Sm2Algorithm`, `Collection`, `ReviewSession` |
| `ai_engine` | core | `AiProviderAdapter`, `AiEngine`, `AiContent` |
| `import_pipeline` | core, data | `ImportAdapter`, pipeline stages, `bin/import.dart` |
| `lexicon_sdk` | all runtime packages | `LexiconSdk`, `LexiconSdkBuilder`, capability handles, `Result`, `LkpError` |
| `reference_client` | sdk | Flutter demo app |

Notes:
- `speech_engine` and `ai_engine` do not depend on `lexicon_data`. `lexicon_data` implements the `ConsentStore` interface defined in `speech_engine`. The `lexicon_data -> speech_engine` edge is allowed for this purpose only. `speech_engine` depends only on `lexicon_core`, so the edge adds no cycle.
- `ai_engine` never imports Knowledge_Database types, so AI output cannot reach authoritative tables by construction.
- `lexicon_core`, `lexicon_search`, `lexicon_interactive_text` and `learning_engine` have no Flutter UI dependency. `import_pipeline` runs under `dart run`.
- No package depends on any Consuming_App, including LifeFlow.

## Enforcement
A script (`tool/check_layering.dart`) parses each `pubspec.yaml` `dependencies:` block and fails the build when an edge is outside the allowed graph above or creates a cycle (Requirement 16.8). See [ADR 0006](adr/0006-package-layering.md).
