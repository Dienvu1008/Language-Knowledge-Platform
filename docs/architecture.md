# Architecture

LKP is a Flutter/Dart modular monolith delivered as independently testable Dart packages in one repository. Consuming apps depend only on `lexicon_sdk`. Domain logic is UI-free Dart, so it runs under `dart test` without Flutter and the import pipeline runs under plain `dart run`.

The platform is local-first. It uses two SQLite databases accessed through Drift: Knowledge_Database (read-only at runtime) and User_Database (read-write). No backend exists, and no network call is on the critical path of search, lookup, native TTS, save or history. AI and cloud speech are optional capabilities the SDK reports as unavailable without affecting anything else.

## Runtime composition

```mermaid
graph LR
    App[Consuming App] -->|constructs| Builder[LexiconSdkBuilder]
    Builder -->|registers| Caps[Capability Registry]
    Caps -->|search| SearchCap[SearchCapability]
    Caps -->|lookup| LookupCap[InteractiveLookupCapability]
    Caps -->|tts/asr/pron| SpeechCap[SpeechCapability]
    Caps -->|learning| LearnCap[LearningCapability]
    Caps -->|ai| AiCap[AiCapability - optional]
    SearchCap --> KDB[(Knowledge_Database)]
    LookupCap --> KDB
    LearnCap --> UDB[(User_Database)]
    LearnCap --> KDB
    SpeechCap --> OS[Native OS TTS/ASR]
    AiCap -.->|only if registered| Provider[AI Provider Adapter]
```

`LexiconSdk`, built by `LexiconSdkBuilder`, composes the capabilities registered at startup and reports availability per capability.

## Key decisions

| Decision | Choice | ADR |
|---|---|---|
| Persistence | Drift over SQLite | [0001](adr/0001-drift-sqlite.md) |
| Databases | Two separate files, no cross-file foreign keys | [0002](adr/0002-two-databases.md) |
| Search | SQLite FTS5 virtual tables built at import time | [0003](adr/0003-fts5-search.md) |
| SRS | SM-2 behind `SrsAlgorithm` | [0004](adr/0004-sm2-behind-srsalgorithm.md) |
| AI | Adapter interface and schema validation only | [0005](adr/0005-ai-adapter-only-mvp.md) |
| Packages | Strict layering enforced by an automated check | [0006](adr/0006-package-layering.md) |

## Error handling
Public SDK operations return `Result<T, LkpError>` and never throw to the caller. `LkpError` is a sealed hierarchy: `ValidationError`, `NotFoundError`, `CapabilityUnavailableError`, `MigrationFailedError`, `ImportLicenseError`, `AiSchemaValidationError`, `ConsentRequiredError`, `ProviderUnavailableError`. Each has a machine-readable `code` and a `message` that never contains cloud-bound text or user notes. Database-open failures surface as typed errors at the `lexicon_data` boundary.

`OrphanResolver` failures (for example a malformed `id_remap.json`) do not abort a Dataset_Release swap. Unresolved ids are treated as orphaned, which keeps the data.

## Extension points (Requirement 20)
- New languages: data only. Per-language `LanguageStrategy` (tokenize, normalize) registered by `LanguageCode`, with `DefaultUnicodeStrategy` as the fallback.
- New import sources: an `ImportAdapter` implementation, with no change to the pipeline stages.
- New TTS, ASR and AI providers: adapters, with no change to Lookup_Engine or Learning_Engine interfaces.
- Sync: writable records carry `id` and `last_modified`.

## Reference_Client
`reference_client` is a Flutter app that consumes the platform only through the SDK. It has a search screen, a Lexeme detail screen (senses, translations, examples, pronunciation, attribution, source and license), a lookup bottom sheet bound to one `LookupSession`, native TTS playback, save to Collection, and lookup history. Offline, it answers only from the installed Dataset_Release and returns no result for absent records.
