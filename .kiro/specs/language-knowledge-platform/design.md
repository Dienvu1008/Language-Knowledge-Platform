# Design Document

## Overview

The Language Knowledge Platform (LKP) is a Flutter/Dart modular monolith delivered as a set of
independently testable Dart packages under a single repository (a "mono-repo of packages", not a
single `lib/` tree). Consuming applications depend only on `lexicon_sdk`. All domain logic is
UI-free Dart so it runs under `dart test` without a Flutter runtime, which is required for CI
speed and for the command-line import pipeline (Requirement 4.8).

The platform is local-first: two independent SQLite databases accessed through Drift
(Knowledge_Database, read-only at runtime; User_Database, read-write), no backend service, and no
network call on the critical path of search, lookup, TTS (native provider), save, or history
(Requirement 17.4). AI and cloud speech are optional capabilities that the SDK can report as
unavailable without breaking any other capability.

The initial Dataset_Release covers English–Vietnamese, built by a repeatable, licensed import
pipeline (Requirement 4). The domain model (Requirement 1) carries no language pair assumption, so
a second language pair is a data and configuration change, not a core-package change
(Requirement 20.1).

### Key design decisions

| Decision | Choice | Rationale |
|---|---|---|
| Persistence layer | Drift over `sqlite3` (via `drift_sqflite`/`sqlite3_flutter_libs`) | Typed queries, generated migrations, first-class FTS5 and JSON1 support, mature Flutter/Dart integration. See "Database Technology Evaluation" below. |
| Full-text search | SQLite FTS5 virtual tables (via Drift `.drift` files) | Built into the bundled `sqlite3` library, no extra native dependency, supports prefix queries and custom ranking, meets the 100k-Lexeme/100ms budget (Requirement 5.12) without a bundled search engine. |
| Two databases vs. one | Two separate `.sqlite` files, two separate Drift `GeneratedDatabase` classes, no ATTACH-based cross-database foreign keys | Requirement 3.1/3.7 mandate physical separation so a Dataset_Release swap cannot touch user data; Drift does not support cross-database foreign key constraints, which is actually the desired behavior here. |
| SRS algorithm | SM-2 variant (Anki-style) for the MVP, behind an `SrsAlgorithm` interface | Requirement 13 only asks for a scheduling foundation; SM-2 needs no training corpus and is `O(1)` per review, unlike FSRS which calibrates best with user-specific review history ([FSRS vs SM-2 comparison](https://www.remnote.com/blog/spaced-repetition-algorithms)). The interface boundary allows swapping to FSRS post-MVP without a schema change beyond adding optional columns. |
| AI integration | Adapter interface + schema validation, zero production providers in MVP | Requirement 14.10 explicitly limits MVP to interfaces and a contract. |
| Package manager | Dart/Flutter melos-style workspace (or plain path dependencies) with one `pubspec.yaml` per package | Enforces the dependency direction (Requirement 16.5/16.6) through the package graph itself, not just convention. |

## Architecture

### Package graph

Each box is a Dart package. Arrows point from a package to its dependency. `lexicon_core` sits at
the bottom with no Platform dependency (Requirement 16.5); no arrow points back "down" the graph
(Requirement 16.6).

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

Notes:
- `speech_engine` depends only on `lexicon_core` (for `Language_Code`) — it has no dependency on
  `lexicon_data`, so TTS/ASR can be unit-tested with zero database setup.
- `ai_engine` depends only on `lexicon_core`; it never imports `lexicon_data` types, which makes
  Requirement 14.6 ("SHALL NOT write AI-generated content into authoritative Knowledge_Database
  records") true by construction — there is no code path through which it could.
- `import_pipeline` is a separate executable package (a `bin/` entry point) so it can run under
  plain `dart run` without `flutter` (Requirement 4.8).
- A `melos bootstrap` + a custom `dart run tool/check_layering.dart` script (or the
  `package:import_sorter`/`very_good_analysis` dependency-direction lints) parses each
  `pubspec.yaml`'s `dependencies:` block and fails CI if an edge violates the allowed graph above
  (Requirement 16.8).

### Runtime composition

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

The SDK's single entry point (`LexiconSdk`, built by `LexiconSdkBuilder`) composes whichever
capabilities were registered at startup and reports availability per capability
(Requirement 16.3, 16.4, 14.1, 14.8).

## Database Technology Evaluation (Requirement 19.5)

| Criterion | SQLite (raw, via `sqlite3` package) | Drift |
|---|---|---|
| Size | Same underlying engine; Drift adds a thin generated-code layer (~a few hundred KB of generated Dart, no runtime size cost on the native library). | Same. |
| Full-text search | FTS5 available through raw SQL. | FTS5 available through `.drift` files with `sqlite_module: [fts5]` build option; typed row classes generated automatically ([Drift extensions docs](https://drift.simonbinder.eu/sql_api/extensions/)). |
| Indexing | Manual `CREATE INDEX` SQL. | Declared on table definitions (`@TableIndex`) or in `.drift` files; same SQL emitted. |
| Migrations | Hand-written `onUpgrade` callbacks with manual version checks. | `MigrationStrategy` with a `Migrator` API, step-by-step `stepByStep` helper, and a schema-verifier test utility (`drift_dev schema generate`) that can assert a migration from any prior exported schema reaches the current schema — directly supports Requirement 18.7. |
| Offline performance | Native SQLite, no network. | Identical (Drift is a layer over the same engine, not a replacement). |
| Import performance | Raw prepared statements, full control over batching. | Drift's `batch()` API wraps prepared statements and transactions; benchmarked by the community as within a few percent of raw `sqlite3` for bulk insert when using `batch()` rather than row-by-row `insert()`. |
| Cross-platform | `sqlite3` package ships native binaries for Android, iOS, macOS, Windows, Linux. | Same package underneath; Drift adds `drift_flutter` for standard platform setup. |
| Concurrency | Single-writer, multiple-reader is SQLite's native model; raw access requires manual connection management per isolate. | Drift's `NativeDatabase.createInBackground` runs the database on a background isolate with a stream-based query API out of the box, reducing UI-thread jank risk. |
| Versioning / schema tooling | None built in. | `drift_dev` can export/verify schema snapshots per version, which is used directly for the migration test suite (Requirement 18.7). |

**Decision**: Drift. The generated-code overhead is justified by: compile-time-checked queries
(fewer runtime SQL errors), built-in FTS5 typed bindings, and schema-version verification tooling
that directly satisfies the migration-test requirement. Raw `sqlite3` remains available as an
escape hatch for the rare custom query Drift cannot express (Drift supports raw SQL interpolation
for exactly this case).

## Components and Interfaces

### `lexicon_core`

Pure Dart. Defines:
- Entities: `Language`, `Lexeme`, `LexemeForm`, `WordSense`, `Translation`, `Pronunciation`,
  `ExampleSentence`, `WordRelation`, `SourceRecord` (Requirement 1.1), plus `ProvenanceRecord`,
  `VerificationStatus`, `ContentOrigin`.
- Value types: `LanguageCode` (BCP 47 wrapper with parsing/validation), `StableId`.
- Repository interfaces (no implementation): `LexemeRepository`, `WordSenseRepository`,
  `TranslationRepository`, `PronunciationRepository`, `ExampleRepository`, `WordRelationRepository`.
- Per-language strategy interface: `LanguageStrategy` with `tokenize(String text)` and
  `normalize(String text)`, looked up from a `LanguageStrategyRegistry` keyed by `LanguageCode`,
  falling back to `DefaultUnicodeStrategy` when nothing is registered (Requirement 20.2, 20.3).

This package has zero `pubspec.yaml` dependencies on any other Platform package and zero Flutter
dependency (Requirement 1.12, 16.5).

### `lexicon_data`

Depends on `lexicon_core`. Implements:
- Two Drift database classes: `KnowledgeDatabase` (generated from `knowledge_schema.drift`,
  opened with `QueryExecutor.readOnly` wrapper after open) and `UserDatabase` (generated from
  `user_schema.drift`, read-write).
- Repository implementations that translate Drift row classes to `lexicon_core` entities, so no
  Drift type ever crosses the `lexicon_core` boundary (Requirement 16.2).
- `KnowledgeDatabaseInstaller`: copies a bundled or downloaded Dataset_Release `.sqlite` file into
  the app's writable directory, verifies its checksum against the `DatasetRelease.checksum`
  manifest, and swaps the active file atomically (write to a `.tmp` path, `rename()` over the old
  file) so a crash mid-swap cannot corrupt the active database (supports Requirement 3.8, 3.11).
- `UserDatabaseMigrator`: wraps Drift's `MigrationStrategy`, applies `stepByStep` migrations in
  order, and wraps the whole migration in a single transaction so a failed step leaves the
  database file byte-for-byte unchanged (Requirement 3.6).
- `OrphanResolver`: on `KnowledgeDatabase` swap, for every `Saved_Vocabulary_Item` and flashcard
  referencing a `Stable_Identifier`, looks up the id in the new Knowledge_Database; if absent,
  checks the Dataset_Release's id-remap table (`id_remap.json` inside the release bundle) — if a
  replacement id exists, repoints the reference; otherwise flags the item `orphaned` and keeps the
  stored headword/definition snapshot (Requirement 3.9, 3.10).

### `lexicon_search`

Depends on `lexicon_core`, `lexicon_data`. Implements `SearchEngine`:
```dart
abstract class SearchEngine {
  Future<List<SearchResult>> search(
    String query, {
    LanguageCode? sourceLanguage,
    LanguageCode? targetLanguage,
  });
  Future<List<String>> autocomplete(String prefix, {LanguageCode? sourceLanguage});
}
```
- Backed by FTS5 virtual tables `lexeme_fts(lemma, folded_lemma)`,
  `translation_fts(text, folded_text)`, `definition_fts(text)`, maintained by SQLite triggers that
  keep the FTS index in sync with the base tables on insert/update (built at import time, not at
  app runtime, since the Knowledge_Database is read-only).
- `folded_lemma`/`folded_text` columns store the Diacritic_Folding-normalized form (precomputed at
  import time using a Vietnamese diacritic-stripping table) so folded search is a plain FTS5 match
  with no runtime transformation cost (Requirement 5.6).
- Ranking: exact match (non-FTS lookup on the raw column) checked first and always ranked above FTS
  matches (Requirement 5.1); among FTS matches, `bm25()` ranks fuzzy/prefix hits, and an exact
  diacritic match is boosted above a folded-only match when both are present (Requirement 5.7).
- Fuzzy/spelling suggestions (Requirement 5.3) use SQLite's `spellfix1`-equivalent: since
  `spellfix1` is not bundled by default in `sqlite3_flutter_libs`, the design uses a trigram FTS5
  table (`lemma_trigram`) plus an in-memory bounded Damerau-Levenshtein filter (edit distance ≤ 2)
  over the trigram candidate set, avoiding an O(n) scan of all headwords.
- Multiword expressions (Requirement 5.8) are stored as Lexemes whose lemma contains spaces; FTS5
  tokenization is configured with `tokenize = 'unicode61 remove_diacritics 0'` plus a custom
  pre-pass that also indexes the multiword lemma as a single token so a query matching the full
  phrase ranks it as one entry.
- Empty/whitespace-only queries short-circuit to `[]` before touching the database
  (Requirement 5.13).

### `lexicon_interactive_text` (Lookup_Engine)

Depends on `lexicon_core`, `lexicon_search`. Implements:
```dart
abstract class LookupEngine {
  List<Token> tokenize(String text, LanguageCode sourceLanguage);
  Future<LookupResult> lookupToken(
    Token token,
    String surroundingText,
    LanguageCode sourceLanguage,
    LookupContext context,
  );
}
```
- `tokenize` delegates to the `LanguageStrategy` for `sourceLanguage` (Requirement 6.2, 20.2):
  English uses a Unicode word-boundary segmenter plus a multiword-expression matcher that
  greedy-matches the longest known collocation/phrasal-verb starting at each token boundary before
  falling back to single-word tokens (Requirement 6.4). Vietnamese uses a syllable-aware segmenter
  (Vietnamese is space-delimited at the syllable level, not the word level) backed by a
  longest-match dictionary lookup against known multi-syllable headwords.
- `lookupToken` resolution order: (1) multiword match containing the token in `surroundingText`,
  (2) exact lemma match, (3) inflected-form match resolved to its lemma via `LexemeForm` lookup
  (Requirement 6.6), (4) not-found result carrying the token and context (Requirement 6.9). Multiple
  candidates are returned ordered by relevance and flagged `isAmbiguous = true`
  (Requirement 6.5).
- `LookupSession` (Requirement 7) is a plain Dart class — an immutable stack
  (`List<LookupEntry>`) with `push`, `back`, and `isActive` — with no Flutter dependency
  (Requirement 6.11). The Reference_Client binds one `LookupSession` instance to one bottom sheet
  widget and never opens a second sheet while `isActive` is true (Requirement 7.6, 7.7).
- Performance: both `SearchEngine` and `LookupEngine` queries run against indexed FTS5/B-tree
  columns; the 100k-Lexeme, 50ms/100ms p95 budgets (Requirement 5.12, 6.12) are validated by the
  benchmark suite described in Testing Strategy, not asserted structurally in this design.

### `speech_engine`

Depends only on `lexicon_core`. Three separate interfaces in one package (acceptable per
Requirement 10.1, which requires separate interfaces, not separate packages):
```dart
abstract class TtsService {
  Future<SpeechResult> speak(String text, LanguageCode language, {String? voiceId, double? rate});
  Future<List<Voice>> listVoices(LanguageCode language);
}

abstract class AsrService {
  Future<TranscriptionResult> transcribeWord(AudioInput input, LanguageCode language);
  Future<TranscriptionResult> transcribeSentence(AudioInput input, LanguageCode language);
}

abstract class PronunciationAssessor {
  Future<PronunciationAssessment> assess(AudioInput input, String referenceText, LanguageCode language);
}
```
- `TranscriptionResult` contains only `{text, languageCode}` — no score field exists on the type,
  so Requirement 10.3 ("SHALL NOT return pronunciation scores") is enforced by the type signature.
- `PronunciationAssessment` contains `{phoneme, vowelConsonant, syllable, wordStress,
  sentenceStress, rhythm, intonation, fluency}` score fields (Requirement 10.4). The MVP ships this
  interface with zero implementations registered (Requirement 10.7); `SDK.capability(pronunciationAssessment)`
  reports `unavailable` (Requirement 10.6).
- `TtsService` provider chain: `TtsProviderChain` tries providers in order — local audio asset
  lookup, then any enabled optional (cloud) provider, then `NativeOsTtsProvider` — falling back to
  native on any provider exception or unavailability (Requirement 9.2, 9.3).
- Consent and provider preference live in `speech_engine`'s own small `ConsentStore` interface,
  implemented in `lexicon_data` against the User_Database (`consent_grants` table) so consent
  persists without `speech_engine` depending on `lexicon_data` directly — `lexicon_data` implements
  the `ConsentStore` interface defined in `speech_engine`, keeping the dependency arrow pointing
  the required direction (Requirement 11.5).
- On-device-before-cloud preference (Requirement 11.3) and the ASR fallback matrix
  (Requirement 11.6, 11.7) are implemented as a pure decision function
  `chooseAsrProvider(deviceSupports, cloudSupports, hasConsent) -> ProviderChoice`, independently
  unit/property-testable without any real audio I/O.

### `learning_engine`

Depends on `lexicon_core`, `lexicon_data`. Implements:
```dart
abstract class LearningEngine {
  Future<void> saveWordSense(StableId wordSenseId);
  Future<void> removeSavedItem(StableId savedItemId);
  Future<Collection> createCollection(String name);
  Future<void> addToCollection(StableId savedItemId, StableId collectionId);
  Future<ReviewSession> startReviewSession(DateTime now);
  Future<void> submitReview(StableId flashcardId, ReviewRating rating, DateTime now);
  Future<LookupHistoryPage> getLookupHistory();
  Future<Uint8List> exportBackup();
  Future<void> restoreBackup(Uint8List data);
}
```
- `saveWordSense` upserts on `(wordSenseId)` uniqueness, so saving an already-saved sense is a
  no-op on the row count (Requirement 12.3).
- Deleting a `Saved_Vocabulary_Item` cascades (application-level, not a DB `ON DELETE CASCADE`
  across what are logically separate concerns within the same User_Database) to remove collection
  memberships, tags, note, and **permanently deletes** (hard delete, no soft-delete/archive column)
  its flashcard row (Requirement 12.9, 12.13).
- `SrsScheduler` (see Data Models) is injected into `LearningEngine`, not hard-coded, so the
  algorithm can be swapped (interface `SrsAlgorithm`).
- `exportBackup`/`restoreBackup` serialize/deserialize the entire User_Database content to a single
  file (a zipped SQLite file copy, or a JSON dump — the design picks a **raw file copy** of the
  User_Database's SQLite file, since Drift/SQLite files are already a complete, portable
  snapshot — restoring is a file replace guarded by the same migration path used for normal
  startup) (Requirement 12.10, 12.11).
- `learning_engine` never imports a Knowledge_Database Drift table type; it only ever receives/
  returns `StableId` values and `lexicon_core` entities (Requirement 12.12).

### `ai_engine`

Depends only on `lexicon_core`. Implements:
```dart
abstract class AiProviderAdapter {
  Future<AiResponse> request(AiRequest request);
}

abstract class AiEngine {
  Future<Result<AiContent, AiError>> generate(AiRequest request, {required JsonSchema outputSchema});
}
```
- `AiEngine.generate` calls the registered `AiProviderAdapter`, validates the raw response against
  `outputSchema` (a JSON Schema object), and only returns success if validation passes
  (Requirement 14.4, 14.5). On success, it wraps the content in `AiContent` carrying
  `{contentOrigin: aiGenerated, providerName, modelId, timestamp, verificationStatus: unverified}`
  (Requirement 14.3).
- `AiContent` is a distinct type from any `lexicon_core` authoritative entity — the SDK's AI
  capability surface returns `AiContent`, never a `WordSense` or `Translation`
  (Requirement 14.7). There is no method on any repository that accepts an `AiContent` for
  persistence into the Knowledge_Database, which is what makes Requirement 14.6 true by
  construction.
- Cloud consent check happens before any request leaves the device, reusing the same
  `ConsentStore` interface pattern as `speech_engine` (Requirement 14.9).

### `import_pipeline`

Depends on `lexicon_core`, `lexicon_data`. A standalone executable (`bin/import.dart`) runnable via
`dart run` (Requirement 4.8). Stages run strictly in order as composable functions:
```
Source -> Import -> Normalize -> Validate -> Enrich -> Quality Review -> Publish
```
- `ImportAdapter` interface: `Stream<RawRecord> read(SourceConfig config)`. New adapters implement
  this interface and are registered in a list passed to the pipeline's entry point — the pipeline
  stages themselves never change when an adapter is added (Requirement 20.4).
- `Normalize` applies Unicode NFC via Dart's `unicode` package or a hand-rolled NFC table
  (Requirement 4.5).
- `Validate` runs each record through `lexicon_core` entity constructors/validators; constructor
  failures are caught and written as `ValidationReportEntry {recordId, violatedConstraint}`
  (Requirement 4.4), and the record is excluded from the in-memory publish set.
- `Enrich` is a distinct stage (e.g., deriving a `folded_lemma` column, or computing Stable_Identifiers
  for new records) whose output records set their own `ContentOrigin`/`VerificationStatus`, separate
  from the stage that ingested the original record (Requirement 4.6).
- `Publish` writes a fresh Knowledge_Database SQLite file, computes a SHA-256 checksum over the file,
  counts rows per entity type, and writes a `release_manifest.json` `{version, checksum, counts}`
  next to the `.sqlite` file (Requirement 4.7).
- **Determinism** (Requirement 4.9): Stable_Identifiers are derived deterministically from
  `(sourceAdapterName, sourceRecordKey)` via a stable hash (e.g., UUID v5 with a fixed namespace),
  not from insertion order or wall-clock time, and the pipeline sorts records by this id before
  writing, so two runs on identical input produce byte-identical `.sqlite` output (SQLite's
  `VACUUM`-then-checksum step removes any incidental page-ordering nondeterminism).
- License gate: before the `Import` stage runs for a given source, the pipeline checks a
  `SourceLicenseManifest` entry; if the license id or attribution text is missing, the source is
  rejected and no records from it enter the pipeline at all (Requirement 4.13, 4.14).

### Data source and licensing assessment (Requirement 4.10, 4.11)

| Source | License | Attribution duty | Quality | Language coverage | Field mapping | Provenance capture |
|---|---|---|---|---|---|---|
| Wiktionary (raw dumps) | CC BY-SA 4.0 and GFDL (dual) | Must credit "Wiktionary contributors" with a link to the article/history for edited content | High for English, variable depth for Vietnamese-as-target glosses | Broad; English edition documents many languages' vocabulary including Vietnamese translations | Raw wikitext requires parsing; not used directly — consumed via Kaikki/Wiktextract instead | `ContentOrigin.imported`, source="wiktionary", license="CC-BY-SA-4.0" |
| Kaikki / Wiktextract | Inherits Wiktionary's CC BY-SA 4.0 / GFDL ([kaikki.org license note](https://kaikki.org/simplewiktionary/index.html)) | Same as Wiktionary; Kaikki requests credit to both Wiktionary and the Wiktextract project | High — structured JSON with senses, forms, pronunciations, translations already parsed ([wiktextract GitHub](https://github.com/tatuylonen/wiktextract)) | Processes the English Wiktionary edition, which documents Vietnamese headwords and EN→VI/VI→EN translation glosses | JSON maps near-1:1 to `Lexeme`/`WordSense`/`Translation`/`Pronunciation` — this is the **primary MVP import adapter** | Per-record source URL + dump date captured as `ProvenanceRecord.importTimestamp`/`datasetVersion` |
| Wikidata Lexemes | CC0 (data) | None legally required, but crediting Wikidata is best practice | Structured but sparser lexical coverage than Wiktextract for Vietnamese | Broad but uneven depth per language | Lexeme/Sense/Form model maps conceptually to `lexicon_core` types but requires a separate adapter; good source for `WordRelation` (uses Wikidata's lexical relation statements) | `ContentOrigin.imported`, license="CC0-1.0" |
| Tatoeba | CC BY 2.0 FR (sentences), per-sentence attribution to contributor username | Must retain per-sentence attribution | High for common vocabulary, example sentences only (no definitions) | Strong EN and growing VI sentence pairs | Maps to `ExampleSentence` (+ `Translation` when a VI pair exists) | Per-sentence `ProvenanceRecord` with contributor name as attribution text |
| Wikimedia Commons | Mixed (CC BY-SA, CC BY, public domain) per file | Attribution text is file-specific, must be captured per asset | Audio pronunciation files vary in coverage per headword | Limited Vietnamese audio coverage | Maps to `Pronunciation.audioAssetReference` / `MediaAsset` | Per-file license id and attribution captured individually, required before any file import (Requirement 4.11) |

**MVP import decision**: Kaikki/Wiktextract is the sole source for the first Dataset_Release
(Requirement 4.12), since it already provides parsed senses, forms, pronunciations, and
translations under a single clear CC BY-SA 4.0 obligation, minimizing per-record licensing
complexity for the MVP. Tatoeba and Wikimedia Commons are documented here as the first two
post-MVP source additions, each requiring its own `ImportAdapter` and `SourceLicenseManifest`
entry before any import, with no change to the pipeline stage sequence (Requirement 20.4).

## Data Models

### Knowledge_Database schema (read-only at runtime)

```mermaid
erDiagram
    LANGUAGE {
        string code PK
        string name
    }
    LEXEME {
        string stable_id PK
        string lemma
        string folded_lemma
        string language_code FK
        string part_of_speech
        string source_record_id FK
    }
    LEXEME_FORM {
        string stable_id PK
        string lexeme_id FK
        string form_text
        string kind
    }
    WORD_SENSE {
        string stable_id PK
        string lexeme_id FK
        string definition_text
        string definition_language_code FK
        int sense_order
        string source_record_id FK
    }
    TRANSLATION {
        string stable_id PK
        string word_sense_id FK "nullable"
        string lexeme_id FK "nullable, used when sense unknown"
        bool sense_unknown
        string target_text
        string folded_target_text
        string target_language_code FK
        string source_record_id FK
    }
    PRONUNCIATION {
        string stable_id PK
        string lexeme_id FK "nullable"
        string lexeme_form_id FK "nullable"
        string ipa
        string region
        string audio_asset_ref
        string source_record_id FK
    }
    EXAMPLE_SENTENCE {
        string stable_id PK
        string word_sense_id FK "nullable"
        string lexeme_id FK "nullable"
        string text
        string language_code FK
        string source_record_id FK
    }
    WORD_RELATION {
        string stable_id PK
        string from_lexeme_id FK
        string to_lexeme_id FK
        string relation_type
        string source_record_id FK
    }
    SOURCE_RECORD {
        string id PK
        string source_name
        string license_id
        string attribution_text
        string language_code
        datetime import_timestamp
        string dataset_version
        string verification_status
        string content_origin
    }
    GRAMMAR_LINK {
        string word_sense_id FK
        string grammar_rule_id
    }
    MEDIA_LINK {
        string entity_stable_id FK
        string media_asset_id FK
    }
    MEDIA_ASSET {
        string id PK
        string media_type
        string license_id
        string attribution_text
        string source_reference
    }
    DATASET_RELEASE {
        string version PK
        string checksum
        datetime published_at
    }
    ID_REMAP {
        string old_stable_id PK
        string new_stable_id
        string dataset_release_version FK
    }

    LEXEME ||--o{ LEXEME_FORM : has
    LEXEME ||--o{ WORD_SENSE : has
    WORD_SENSE ||--o{ TRANSLATION : "maps to (when known)"
    LEXEME ||--o{ TRANSLATION : "maps to (when sense unknown)"
    LEXEME ||--o{ PRONUNCIATION : has
    WORD_SENSE ||--o{ EXAMPLE_SENTENCE : illustrates
    LEXEME ||--o{ WORD_RELATION : "from/to"
    LEXEME }o--|| LANGUAGE : "in"
    LEXEME ||--|| SOURCE_RECORD : "provenance"
    WORD_SENSE ||--|| SOURCE_RECORD : "provenance"
    WORD_SENSE ||--o{ GRAMMAR_LINK : "reserved for"
    MEDIA_LINK }o--|| MEDIA_ASSET : references

    LEXEME_FTS["lexeme_fts (FTS5 virtual)"]
    TRANSLATION_FTS["translation_fts (FTS5 virtual)"]
    DEFINITION_FTS["definition_fts (FTS5 virtual)"]
```

Key points:
- Every entity in Requirement 2.1's list carries a `source_record_id` foreign key into
  `SOURCE_RECORD`, which holds the full `ProvenanceRecord` (Requirement 2.1, 2.2).
  `SOURCE_RECORD` additionally has an `update_history` JSON column (list of
  `{datasetVersion, changeSummary, timestamp}`) appended to on each Dataset_Release that changes
  the record (Requirement 2.3).
- `TRANSLATION.sense_unknown` plus nullable `word_sense_id`/`lexeme_id` implement the two linking
  modes from Requirement 1.4/1.5 as a single table rather than two parallel tables, keeping query
  code uniform.
- `GRAMMAR_LINK` and `MEDIA_LINK` are reserved link tables with no corresponding grammar-curriculum
  tables in the MVP (Requirement 15.1, 15.2, 15.6) — they exist so a later grammar/media package can
  populate them without an `ALTER TABLE` on `WORD_SENSE` or `LEXEME`.
- `ID_REMAP` is shipped inside a Dataset_Release bundle (not hand-edited) and consumed once at
  install time by `OrphanResolver`.
- `lexeme_fts`, `translation_fts`, `definition_fts` are FTS5 virtual tables built once at import
  time (part of the `Publish` stage), not maintained by runtime triggers, since the
  Knowledge_Database never changes at runtime.

### User_Database schema (read-write)

```mermaid
erDiagram
    SAVED_VOCABULARY_ITEM {
        string id PK
        string word_sense_stable_id
        string headword_snapshot
        string definition_snapshot
        bool is_orphaned
        datetime created_at
        datetime last_modified
    }
    COLLECTION {
        string id PK
        string name
        datetime created_at
        datetime last_modified
    }
    COLLECTION_MEMBERSHIP {
        string saved_item_id FK
        string collection_id FK
    }
    TAG {
        string saved_item_id FK
        string tag_text
    }
    NOTE {
        string saved_item_id FK "unique"
        string text
    }
    FLASHCARD {
        string id PK
        string saved_item_id FK "unique"
        string front
        string back
        string algorithm_state_json
        datetime next_review_time
        datetime last_modified
    }
    REVIEW_HISTORY {
        string id PK
        string flashcard_id FK
        int rating
        datetime reviewed_at
        datetime previous_next_review_time
        datetime new_next_review_time
    }
    REVIEW_SESSION {
        string id PK
        datetime started_at
        datetime ended_at "nullable"
        string state
    }
    LOOKUP_HISTORY_ENTRY {
        string id PK
        string word_sense_stable_id
        string query_text
        string lookup_context_json
        datetime looked_up_at
    }
    CONSENT_GRANT {
        string provider_name PK
        bool granted
        datetime recorded_at
    }
    USER_PREFERENCE {
        string key PK
        string value_json
    }
    SKILL_PROGRESS {
        string skill PK
        string cefr_level "nullable"
        string progress_json
        datetime last_modified
    }

    SAVED_VOCABULARY_ITEM ||--o{ COLLECTION_MEMBERSHIP : "belongs to"
    COLLECTION ||--o{ COLLECTION_MEMBERSHIP : contains
    SAVED_VOCABULARY_ITEM ||--o{ TAG : has
    SAVED_VOCABULARY_ITEM ||--o| NOTE : has
    SAVED_VOCABULARY_ITEM ||--o| FLASHCARD : has
    FLASHCARD ||--o{ REVIEW_HISTORY : logs
```

- Every writable entity carries `id` (a stable record identifier, independent from
  Knowledge_Database Stable_Identifiers) and `last_modified` to support a later sync feature
  (Requirement 20.6).
- `SAVED_VOCABULARY_ITEM.word_sense_stable_id` references the Knowledge_Database by
  `Stable_Identifier` value only — a plain text column, not a SQLite `FOREIGN KEY`, since the two
  databases are separate files and Drift/SQLite cannot enforce a cross-file foreign key
  (Requirement 3.7).
- `FLASHCARD.algorithm_state_json` stores the `SrsAlgorithm`-specific state (for SM-2: repetition
  count, ease factor, interval in days) as an opaque JSON blob keyed by an `algorithm` discriminator
  field, so swapping `SrsAlgorithm` implementations later does not require a schema migration for
  existing rows (old rows simply keep their old discriminator and old algorithm logic can still
  read them).
- `REVIEW_SESSION.state` is one of `started`, `ended` — an explicit column rather than inferring
  state from `ended_at IS NULL`, to satisfy Requirement 13.9's "track the started review session as
  a distinct state" literally.

### SM-2-derived SRS algorithm (Requirement 13.2, 13.5, 13.6)

```dart
abstract class SrsAlgorithm {
  SrsState initial();
  SrsState schedule(SrsState previous, ReviewRating rating, DateTime now);
}
```
`Sm2Algorithm` keeps `{repetitions, easeFactor, intervalDays}`. On a review:
- `rating < 3` (fail): `repetitions = 0`, `intervalDays = 1`.
- `rating >= 3` (pass): `repetitions += 1`; `intervalDays` grows by the classic SM-2 formula
  (`interval * easeFactor`, with `interval = 1` after the first pass and `6` after the second);
  `easeFactor` is adjusted by the standard SM-2 ease delta and floored at `1.3`.
- `nextReviewTime = now + intervalDays`.

This directly gives the monotonicity property required by Requirement 13.6: a strictly higher
rating than a previous review, applied to the same prior state, can only grow or hold
`intervalDays`, never shrink it below what a lower rating would have produced.

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a
system — essentially, a formal statement about what the system should do. Properties serve as the
bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Lexeme-WordSense ownership cardinality

For any Lexeme constructed with a list of WordSenses, the Lexeme exposes exactly that list of
owned WordSenses, including the empty list.

**Validates: Requirements 1.2**

### Property 2: Translation linking follows sense knowledge

For any Translation import record, if the source identifies a WordSense, the stored Translation
links to that WordSense and `sense_unknown` is false; if the source does not identify a WordSense,
the stored Translation links to the Lexeme and `sense_unknown` is true — and in both cases exactly
one of the two links is non-null.

**Validates: Requirements 1.4, 1.5**

### Property 3: Provenance presence

For any Lexeme, WordSense, Translation, ExampleSentence, Pronunciation, or WordRelation produced
by the Import_Pipeline, the record has a non-null, fully populated ProvenanceRecord containing
source name, license identifier, attribution text, Language_Code, import timestamp, dataset
version, Verification_Status, and Content_Origin.

**Validates: Requirements 2.1, 2.2**

### Property 4: Missing license rejects import

For any import source configuration lacking a license identifier, the Import_Pipeline rejects the
import, produces zero records in the output Dataset_Release, and reports the missing license.

**Validates: Requirements 2.4, 4.13, 4.14**

### Property 5: AI content defaults to unverified

For any AI_Engine response that passes schema validation, the resulting AiContent has
Content_Origin AI-generated and Verification_Status unverified, regardless of the requested
content.

**Validates: Requirements 2.6, 14.3**

### Property 6: User database migration is all-or-nothing

For any sequence of pending User_Database migrations and any point of injected failure within that
sequence, the User_Database file content after the failed attempt is byte-identical to its content
before the attempt, and the failure is reported.

**Validates: Requirements 3.6**

### Property 7: Dataset_Release swap preserves user records

For any set of User_Database records referencing Knowledge_Database Stable_Identifiers and any
replacement Knowledge_Database (with or without an id-remap table), after the swap every original
User_Database record still exists, either re-pointed to its remapped identifier (when a remap
entry exists) or flagged orphaned with its headword/definition snapshot intact (when no remap
entry exists and the identifier is absent from the new release).

**Validates: Requirements 3.8, 3.9, 3.10**

### Property 8: Rejected Dataset_Release leaves prior release active

For any Dataset_Release replacement that fails verification, the active Knowledge_Database after
the attempt is identical to the Knowledge_Database active before the attempt.

**Validates: Requirements 3.11**

### Property 9: Import determinism

For any fixed set of import inputs, running the Import_Pipeline twice produces two
Dataset_Releases with identical record content and identical Stable_Identifiers for corresponding
records.

**Validates: Requirements 4.9**

### Property 10: Validation excludes and reports constraint violations

For any batch of raw records where some violate a declared model constraint, the published
Dataset_Release excludes exactly the violating records, and the validation report contains one
entry per violating record naming the record and the violated constraint.

**Validates: Requirements 4.4**

### Property 11: NFC normalization is applied and idempotent

For any input text processed by the Normalize stage, the output is in Unicode NFC form, and
re-applying the Normalize stage to already-normalized text produces the same text unchanged.

**Validates: Requirements 4.5**

### Property 12: Exact match outranks non-exact match

For any query that exactly equals a headword in the Knowledge_Database, the search results rank
that Lexeme strictly ahead of every result that is not an exact headword match.

**Validates: Requirements 5.1**

### Property 13: Prefix search returns only matching prefixes

For any non-empty prefix string, every Lexeme returned as an autocomplete suggestion has a
headword starting with that prefix (after case normalization).

**Validates: Requirements 5.2**

### Property 14: Fuzzy suggestions stay within edit distance 2

For any query matching no headword exactly, every spelling suggestion returned has a Damerau-
Levenshtein edit distance of at most 2 from the query.

**Validates: Requirements 5.3**

### Property 15: Diacritic folding matches both forms

For any Vietnamese headword or translation containing diacritics, searching with the diacritic-
stripped form of that text returns the original record, and when both a diacritic-stripped query
match and an exact-diacritic match exist for the same query, the exact-diacritic match ranks
first.

**Validates: Requirements 5.6, 5.7**

### Property 16: Search result structure completeness

For any non-empty search result, each result item contains a non-null entity type, matched field,
Stable_Identifier, headword, gloss, and Language_Code.

**Validates: Requirements 5.9**

### Property 17: Empty query yields empty results

For any query string that is empty or contains only whitespace, search returns an empty result
list without touching the database.

**Validates: Requirements 5.13**

### Property 18: Tokenization never uses naive splitting

For any rendered text and its source Language_Code, every Token produced by the Lookup_Engine has
character offsets that resolve back to a contiguous, non-empty substring of the original text, and
the set of Tokens is produced by the registered LanguageStrategy rather than a plain whitespace or
substring split (verified by asserting multiword/collocation spans are preserved as single Tokens
where a whitespace split would have produced multiple).

**Validates: Requirements 6.1, 6.2**

### Property 19: Multiword preference

For any surrounding text containing a known multiword expression, phrasal verb, or collocation at
the tapped Token's position, `lookupToken` returns the multiword entry ranked ahead of the
single-word entry for the same Token.

**Validates: Requirements 6.4**

### Property 20: Ambiguous lookups are flagged and ordered

For any Token matching more than one Lexeme or WordSense, `lookupToken` returns all matching
candidates, marks the result ambiguous, and orders candidates by relevance to the supplied
Lookup_Context.

**Validates: Requirements 6.5**

### Property 21: Inflected forms resolve to their lemma

For any LexemeForm of kind other than lemma, looking up a Token equal to that form's text resolves
to the Lexeme owning the form's lemma.

**Validates: Requirements 6.6**

### Property 22: Lookup_Context is preserved

For any lookup request, the Lookup_Context supplied in the request is present unchanged on the
returned lookup result.

**Validates: Requirements 6.7**

### Property 23: Not-found result shape

For any Token with no matching Lexeme, `lookupToken` returns a not-found result containing exactly
that Token and that Lookup_Context.

**Validates: Requirements 6.9**

### Property 24: Lookup session push/back is a round trip

For all sequences of N push operations on a Lookup_Session followed by N back operations, the
Lookup_Session returns to its initial state (empty/inactive).

**Validates: Requirements 7.9**

### Property 25: Back navigation semantics by stack depth

For any Lookup_Session with more than one entry, a back operation removes exactly the top entry and
restores the previous entry's Lookup_Context; for any Lookup_Session with exactly one entry, a back
operation ends the session.

**Validates: Requirements 7.3, 7.4**

### Property 26: Lookup history append and ordering

For any sequence of completed lookups with history recording enabled, the Lookup_History contains
one entry per lookup with the correct Stable_Identifier, query text, Lookup_Context, and timestamp,
and retrieving the history returns entries ordered by timestamp, newest first.

**Validates: Requirements 8.1, 8.2**

### Property 27: History recording respects the disabled flag

For any sequence of completed lookups while history recording is disabled, no new Lookup_History
entries are created.

**Validates: Requirements 8.5**

### Property 28: History deletion removes exactly the targeted entries

For any Lookup_History containing N entries, deleting one entry leaves N-1 entries with the
targeted entry absent, and clearing history leaves zero entries.

**Validates: Requirements 8.3, 8.4**

### Property 29: TTS provider fallback order

For any speak request where the preferred provider (local asset or enabled optional provider)
raises an error or reports unavailability, the TTS_Service falls back to the native OS provider
and still returns a result (or a voice-not-found error naming the Language_Code if the native
provider also lacks a voice for it).

**Validates: Requirements 9.2, 9.3, 9.4**

### Property 30: ASR never returns a pronunciation score

For any transcription result produced by the ASR_Service, the result contains only text and
Language_Code fields and exposes no pronunciation score field.

**Validates: Requirements 10.3**

### Property 31: ASR provider selection decision table

For any combination of on-device Language_Code support, cloud Language_Code support, and consent
state, `chooseAsrProvider` selects the on-device provider when it supports the language; otherwise
selects the cloud provider only when the cloud provider supports the language and consent has been
granted; otherwise rejects the request and sends no data.

**Validates: Requirements 11.3, 11.6, 11.7**

### Property 32: Consent gates cloud requests

For any request that would send audio or text to a cloud provider lacking a recorded consent
grant, the request is rejected before any data is sent.

**Validates: Requirements 11.4**

### Property 33: Saving a WordSense is idempotent on identity

For any WordSense and any number of repeated save operations on it, the User_Database contains
exactly one Saved_Vocabulary_Item for that WordSense after all operations complete.

**Validates: Requirements 12.3**

### Property 34: Independent sense-level saving

For any Lexeme with two or more WordSenses, saving one WordSense does not create or affect a
Saved_Vocabulary_Item for a different WordSense of the same Lexeme.

**Validates: Requirements 12.2**

### Property 35: Collection deletion preserves saved items

For any Collection containing Saved_Vocabulary_Items, deleting the Collection leaves every one of
those Saved_Vocabulary_Items present in the User_Database, only removing the membership links.

**Validates: Requirements 12.6**

### Property 36: Removing a saved item cascades completely and permanently

For any Saved_Vocabulary_Item with collection memberships, tags, a note, and a flashcard, removing
it deletes all of those associated records (including a hard delete of the flashcard, leaving no
archived copy) and removes the item itself.

**Validates: Requirements 12.9, 12.13**

### Property 37: Backup export/restore round trip

For any valid User_Database content, exporting to a backup file and then restoring from that file
produces User_Database content equivalent to the original (same rows, same field values, ignoring
incidental storage encoding differences).

**Validates: Requirements 12.11**

### Property 38: SRS next review time is a pure function of state, rating, and time

For any previous SrsState, review rating, and current time, `schedule` is deterministic (same
inputs always produce the same output state and next review time) and the next review time is
strictly after `now`.

**Validates: Requirements 13.2, 13.3**

### Property 39: Due flashcard filtering

For any set of flashcards with varying next review times and any supplied current time, the
flashcards returned as due are exactly those whose next review time is not later than the supplied
current time.

**Validates: Requirements 13.4**

### Property 40: Higher rating never schedules earlier

For any prior SrsState and any two ratings where one is strictly higher than the other, scheduling
with the higher rating produces a next review time that is not earlier than the next review time
produced by scheduling the lower rating from the same prior state.

**Validates: Requirements 13.6**

### Property 41: AI schema validation gate

For any provider response that does not conform to the declared output schema, `AiEngine.generate`
returns a validation error and no AiContent; for any response that conforms, it returns AiContent
and no error.

**Validates: Requirements 14.4, 14.5**

### Property 42: AI unavailability leaves other capabilities unaffected

For any SDK instance where the AI_Engine is unregistered or reports offline, invoking a non-AI
capability (search, lookup, TTS, saved vocabulary, collections) completes normally and
independently of the AI capability's availability.

**Validates: Requirements 14.1, 14.8**

### Property 43: Package dependency direction has no cycle

For the declared package dependency graph, there is no path from `lexicon_core` to any other
Platform package, and no cycle exists among any Platform packages.

**Validates: Requirements 16.5, 16.6**

## Property Reflection

Several properties were consolidated to avoid redundancy:
- Diacritic folding and diacritic-exact-match ranking were merged into Property 15, since testing
  the ranking tie-break only makes sense in the presence of folding behavior — they share one
  generator (a Vietnamese headword with and without diacritics).
- Lookup-session back-navigation-by-depth (Property 25) and the N-push/N-back round trip
  (Property 24) are kept separate rather than merged: Property 24 is a global round-trip invariant
  over arbitrary sequences, while Property 25 pins down the exact one-step semantics at each stack
  depth. Collapsing them would lose the one-step behavioral guarantee that Requirement 7.3/7.4
  state explicitly.
- Cascading delete of collection memberships, tags, note, and flashcard (Requirement 12.9) was
  combined into a single Property 36 rather than four separate properties, since they are all one
  "remove everything associated" operation triggered by one action and checked against one
  resulting state.
- TTS provider fallback (9.2) and voice-not-found error (9.4) were combined into Property 29
  because 9.4 is simply the terminal case of the same fallback chain when even the native provider
  lacks a voice.
- ASR provider selection (11.3, 11.6, 11.7) was combined into a single decision-table property
  (Property 31) since all three acceptance criteria describe branches of one pure function.

## Error Handling

- All public SDK operations return a `Result<T, LkpError>` (a sealed class with `Success`/`Failure`
  variants) rather than throwing, so a Consuming_App never needs a bare `try/catch` around normal
  control flow (Requirement 18.10). Internal packages may throw; the SDK boundary is the only place
  exceptions are guaranteed to be converted to `Result`.
- `LkpError` is a sealed hierarchy: `ValidationError`, `NotFoundError`, `CapabilityUnavailableError`,
  `MigrationFailedError`, `ImportLicenseError`, `AiSchemaValidationError`, `ConsentRequiredError`,
  `ProviderUnavailableError`. Each carries a machine-readable `code` and a human-readable `message`,
  never raw text sent to a cloud provider or user note content (Requirement 18.11).
- Database-open failures (corrupt file, missing file) surface as a typed `MigrationFailedError` or
  a dedicated `DatabaseOpenError`, caught at the `lexicon_data` boundary, never as an unhandled
  `SqliteException` escaping to the SDK caller.
- `OrphanResolver` failures (e.g., a malformed `id_remap.json`) do not abort the Dataset_Release
  swap; they degrade to treating every unresolved id as orphaned, since orphaning is always safe
  (data is kept, just flagged) while aborting a swap entirely is a worse failure mode for the user.
- Logging: a `LkpLogger` interface records structured diagnostic events (`{level, code, context}`)
  with an explicit denylist discipline — call sites that handle user notes, recordings, or
  cloud-bound text must pass a redacted summary, never the raw content, enforced by code review and
  a lint rule that flags `logger.log` calls inside files importing the consent/cloud-provider
  modules without a `redacted:` wrapper (Requirement 18.11).

## Testing Strategy

**Dual testing approach.** Unit tests cover specific examples, edge cases, and integration points
(Requirement 18.1–18.3, 18.5–18.8); property-based tests cover the universal properties listed
above across randomized inputs (Requirement 18.4–18.5 overlap with property coverage for search
and lookup).

**Property-based testing library**: [`package:glados`](https://pub.dev/packages/glados) (the
established Dart/Flutter PBT library, QuickCheck-style generators and shrinking) for all 43
properties above. Each property test is configured for a minimum of 100 iterations
(`Glados(..., ExploreConfig(numRuns: 100))` or the package's equivalent iteration-count setting)
and tagged in a comment referencing its design property, e.g.:

```dart
// Feature: language-knowledge-platform, Property 12: Exact match outranks non-exact match
Glados2(any.lexemeList, any.exactQuery).test('exact match ranks first', (lexemes, query) {
  // ...
});
```

**Unit tests** (kept deliberately small in number, per package):
- `lexicon_core`: entity construction edge cases (missing required field, invalid Language_Code
  format), `LanguageStrategyRegistry` default-fallback behavior.
- `lexicon_data`: repository CRUD against an in-memory Drift `NativeDatabase.memory()` instance;
  migration tests that load each prior exported schema (via `drift_dev schema generate` snapshots)
  and assert all rows survive the upgrade (Requirement 18.7); a test that swaps in a newer
  Dataset_Release fixture and asserts User_Database rows remain intact (Requirement 18.8).
- `lexicon_search`: exact/prefix/fuzzy/translation/definition/diacritic/multiword example queries
  against a small fixture Knowledge_Database (Requirement 18.4).
- `lexicon_interactive_text`: tokenization and ambiguity examples against fixture text
  (Requirement 18.5).
- `import_pipeline`: a fixture-dataset run asserting resulting Dataset_Release content and
  provenance (Requirement 18.3).
- `speech_engine`: provider-chain fallback with mocked providers; ASR language-selection decision
  table edge cases.
- `learning_engine`: SM-2 worked examples (first review, multiple consecutive passes, a fail after
  passes) as concrete regression anchors alongside the property tests.
- Offline tests: a CI job variant that disables network access (e.g., via a loopback-only test
  sandbox or a `HttpOverrides` that throws on any socket) and runs search, lookup, TTS-native, save,
  and history operations to confirm no code path attempts a network call (Requirement 18.6).
- Benchmarks: a `benchmark/` suite using `package:benchmark_harness` against a generated
  100,000-Lexeme fixture Knowledge_Database, recording p95 latency for search/autocomplete, lookup,
  and import; results recorded with device identifier and dataset size in a checked-in benchmark
  log (Requirement 18.9, 5.12, 6.12).
- CI gate: the full suite (unit + property + migration + offline + benchmark-smoke) must pass before
  a phase is reported complete (Requirement 18.12).
