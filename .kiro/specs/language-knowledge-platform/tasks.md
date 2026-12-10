# Implementation Plan: Language Knowledge Platform

## Overview

Implementation language: Dart (Flutter for the Reference_Client only). The plan builds the
platform as vertical slices in this order:

1. Foundation: workspace, dependency-direction check, documentation and ADRs, then the
   architecture review gate (Requirement 19.7, 19.9). No large-scale implementation starts until
   the gate is approved.
2. MVP: `lexicon_core`, `lexicon_data`, `import_pipeline` (first Dataset_Release), `lexicon_search`,
   `lexicon_interactive_text`, `learning_engine`, `speech_engine`, `ai_engine` (interfaces only),
   `lexicon_sdk`, and `reference_client`.
3. Post-MVP reservations: tests proving the reserved grammar/media link tables, per-language
   strategy extension, adapter extension, and sync-ready columns work without core changes.

Property tests use `package:glados` with at least 100 iterations per property. Each test carries a
comment `// Feature: language-knowledge-platform, Property N: <title>`.

## Tasks

- [x] 1. Set up workspace, package skeletons, and dependency-direction check
  - [x] 1.1 Create the mono-repo workspace and empty packages
    - Create packages `lexicon_core`, `lexicon_data`, `lexicon_search`, `lexicon_interactive_text`, `learning_engine`, `speech_engine`, `ai_engine`, `import_pipeline`, `lexicon_sdk`, `reference_client`
    - Write one `pubspec.yaml` per package with only the dependency edges allowed by the design's package graph
    - Add the melos (or path-dependency) workspace file, `analysis_options.yaml`, and `glados`/`test` dev dependencies
    - Ensure `lexicon_core`, `lexicon_search`, `lexicon_interactive_text`, and `learning_engine` have no Flutter dependency
    - _Requirements: 16.5, 16.6, 16.7, 16.9, 1.12, 4.8, 20.8_

  - [x] 1.2 Implement the layering check script
    - Write `tool/check_layering.dart` that parses every `pubspec.yaml`, compares dependencies to the allowed graph, detects cycles, and exits non-zero on any violation
    - Fail if any Platform package depends on a Consuming_App or if a non-UI package depends on Flutter
    - _Requirements: 16.5, 16.6, 16.7, 16.8, 16.9_

  - [x] 1.3 Write property test for dependency direction
    - **Property 43: Package dependency direction has no cycle**
    - Generate random package graphs; assert the checker reports no path out of `lexicon_core` and no cycles exactly when the graph is valid
    - **Validates: Requirements 16.5, 16.6**

  - [x] 1.4 Add continuous integration configuration
    - Add a CI workflow that runs `melos bootstrap`, the layering check, `dart analyze`, `dart test --run` per package, and the benchmark smoke run
    - Make the full suite a required pass before a phase is reported complete
    - _Requirements: 18.12, 16.8_

- [x] 2. Create foundation documentation, ADRs, and planning documents
  - [x] 2.1 Write architecture documentation and ADRs
    - Create `docs/` files: vision, requirements, architecture, domain model, data architecture, database schema, package architecture, SDK design (including semantic versioning policy), data sources and licensing, data import pipeline, interactive lookup, speech engine, learning engine, AI engine, security and privacy, performance strategy, roadmap, grammar integration (include the "interested in" + noun/gerund example)
    - Create ADRs under `docs/adr` (context, options, decision, consequences) for Drift/SQLite, two databases, FTS5, SM-2 behind `SrsAlgorithm`, AI adapter-only MVP, package layering
    - Include the SQLite vs Drift evaluation and the five-source license/attribution assessment from the design
    - _Requirements: 19.1, 19.2, 19.5, 4.10, 4.11, 15.7, 16.10_

  - [x] 2.2 Write planning and status documents
    - Create `docs/planning` task documents (identifier, objective, scope, dependencies, deliverables, acceptance criteria, tests, risks, definition of done) grouped as Foundation, MVP, Post-MVP, Future
    - Create `docs/implementation-status.md` with an empty evidence table to be filled with test evidence per completed item
    - _Requirements: 19.3, 19.4, 19.8_

- [x] 3. ARCHITECTURE REVIEW GATE - STOP and wait for the user
  - Halt all implementation here. Present the ADRs, the Drift/SQLite evaluation, the license assessment, and the package graph to the user
  - Require an explicit user approval given at this point in the session. Approval given earlier, in advance, or implied by "start all tasks" does not satisfy this gate
  - Do not start task 4 or any later task until that approval is received
  - If the user requests changes, return to the design (or requirements) before continuing
  - _Requirements: 19.6, 19.7, 19.9_

- [x] 4. Implement `lexicon_core` (domain model)
  - [x] 4.1 Implement value types, results, errors, and logging interface
    - `LanguageCode` (BCP 47 parse/validate), `StableId`, `Result<T, LkpError>` sealed class, sealed `LkpError` hierarchy with `code` and `message`, `LkpLogger` interface with redaction discipline
    - _Requirements: 1.3, 18.10, 18.11_

  - [x] 4.2 Implement entities, provenance types, and repository interfaces
    - Entities: Language, Lexeme, LexemeForm, WordSense, Translation, Pronunciation, ExampleSentence, WordRelation, SourceRecord, ProvenanceRecord, VerificationStatus, ContentOrigin
    - Enforce Translation invariant: exactly one of sense link or lexeme link, with `senseUnknown` set accordingly
    - WordRelation types, LexemeForm kinds, optional media on Lexeme and WordSense; repository interfaces with no implementations
    - Keep AI-generated records at a Verification_Status other than human-verified by constructor rule
    - _Requirements: 1.1, 1.2, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 1.10, 1.11, 1.12, 2.1, 2.2, 2.6, 15.5_

  - [x] 4.3 Implement `LanguageStrategy` and registry
    - `LanguageStrategy` (`tokenize`, `normalize`), `LanguageStrategyRegistry` keyed by `LanguageCode`, `DefaultUnicodeStrategy` fallback
    - _Requirements: 20.2, 20.3_

  - [x] 4.4 Write property test for Lexeme-WordSense ownership
    - **Property 1: Lexeme-WordSense ownership cardinality**
    - **Validates: Requirements 1.2**

  - [x] 4.5 Write property test for Translation linking
    - **Property 2: Translation linking follows sense knowledge**
    - **Validates: Requirements 1.4, 1.5**

  - [x] 4.6 Write unit tests for `lexicon_core`
    - Missing required fields, invalid Language_Code formats, registry default fallback, `Result` behavior
    - _Requirements: 1.3, 1.6, 1.7, 20.3, 18.1_

- [x] 5. Implement `lexicon_data` (storage, migrations, release swap)
  - [x] 5.1 Define the Knowledge_Database Drift schema
    - `knowledge_schema.drift` with all tables from the design ER diagram, `SOURCE_RECORD` with `update_history`, `ID_REMAP`, `DATASET_RELEASE`, reserved `GRAMMAR_LINK` and `MEDIA_LINK`, `MEDIA_ASSET`, FTS5 tables (`lexeme_fts`, `translation_fts`, `definition_fts`, `lemma_trigram`), indexes
    - Open the database read-only at runtime; version the schema independently
    - _Requirements: 3.1, 3.2, 3.3, 2.1, 2.3, 15.1, 15.2, 15.4_

  - [x] 5.2 Define the User_Database Drift schema
    - `user_schema.drift` with saved items, collections, memberships, tags, notes, flashcards, review history, review sessions (explicit `state`), lookup history, consent grants, preferences, skill progress
    - Every writable table carries `id` and `last_modified`; no cross-database foreign keys
    - _Requirements: 3.1, 3.3, 3.7, 13.9, 20.6, 20.7_

  - [x] 5.3 Implement repository implementations
    - Map Drift rows to `lexicon_core` entities so no Drift type crosses the boundary
    - Return typed `Result` failures for database-open errors
    - _Requirements: 1.4, 1.5, 16.2, 18.10_

  - [x] 5.4 Implement `UserDatabaseMigrator`
    - Ordered `stepByStep` migrations in a single transaction, applied before serving requests; failure leaves the file unchanged and returns `MigrationFailedError`
    - _Requirements: 3.4, 3.5, 3.6_

  - [x] 5.5 Write property test for all-or-nothing migration
    - **Property 6: User database migration is all-or-nothing**
    - **Validates: Requirements 3.6**

  - [x] 5.6 Write migration tests from each prior schema
    - Export schema snapshots with `drift_dev schema generate`; assert all rows survive each upgrade
    - _Requirements: 18.7, 3.4_

  - [x] 5.7 Implement `KnowledgeDatabaseInstaller` and `OrphanResolver`
    - Checksum verification, write to `.tmp` then atomic rename, keep prior release on failed verification
    - After swap, repoint references via `id_remap`, otherwise flag orphaned keeping the snapshot; a malformed remap degrades to orphaning
    - _Requirements: 3.8, 3.9, 3.10, 3.11_

  - [x] 5.8 Write property test for release swap
    - **Property 7: Dataset_Release swap preserves user records**
    - **Validates: Requirements 3.8, 3.9, 3.10**

  - [x] 5.9 Write property test for rejected release
    - **Property 8: Rejected Dataset_Release leaves prior release active**
    - **Validates: Requirements 3.11**

  - [x] 5.10 Write repository integration tests and release replacement test
    - Run repositories against real SQLite (`NativeDatabase.memory()`); replace the Knowledge_Database with a newer fixture release and assert all User_Database records intact
    - _Requirements: 18.2, 18.8_

- [x] 6. Implement `import_pipeline` (first Dataset_Release)
  - [x] 6.1 Implement pipeline skeleton, adapter interface, and license gate
    - Ordered stages Source, Import, Normalize, Validate, Enrich, Quality Review, Publish; `ImportAdapter` interface; adapter list passed to the entry point
    - `SourceLicenseManifest` check before Import; reject the source and emit no records when license id or attribution is missing
    - Attach a Provenance_Record naming the adapter source and dataset version to every record
    - _Requirements: 4.1, 4.2, 4.3, 4.13, 4.14, 2.2, 2.4, 20.4_

  - [x] 6.2 Implement Normalize, Validate, and Enrich stages
    - NFC normalization; Validate uses `lexicon_core` constructors, excludes violators, writes `ValidationReportEntry {recordId, violatedConstraint}`
    - Enrich as a separate stage (folded lemma/target text, deterministic Stable_Identifiers via UUID v5) with its own Content_Origin and Verification_Status
    - Append update-history entries when a record changes between releases
    - _Requirements: 4.4, 4.5, 4.6, 2.3_

  - [x] 6.3 Implement the Kaikki/Wiktextract adapter
    - Map JSON entries to Lexeme, WordSense, Translation, Pronunciation, ExampleSentence, with per-record provenance (CC BY-SA 4.0 attribution)
    - _Requirements: 4.11, 4.12, 4.3_

  - [x] 6.4 Implement the Publish stage and CLI entry point
    - Sort by Stable_Identifier, build FTS5 and trigram tables, `VACUUM`, write the `.sqlite`, compute SHA-256, write `release_manifest.json` with version, checksum, per-entity counts; include `id_remap` data
    - `bin/import.dart` runnable with `dart run` and no Flutter runtime
    - _Requirements: 4.7, 4.8, 4.9, 3.10_

  - [x] 6.5 Write property test for provenance presence
    - **Property 3: Provenance presence**
    - **Validates: Requirements 2.1, 2.2**

  - [x] 6.6 Write property test for missing license rejection
    - **Property 4: Missing license rejects import**
    - **Validates: Requirements 2.4, 4.13, 4.14**

  - [x] 6.7 Write property test for import determinism
    - **Property 9: Import determinism**
    - **Validates: Requirements 4.9**

  - [x] 6.8 Write property test for validation exclusion and reporting
    - **Property 10: Validation excludes and reports constraint violations**
    - **Validates: Requirements 4.4**

  - [x] 6.9 Write property test for NFC normalization
    - **Property 11: NFC normalization is applied and idempotent**
    - **Validates: Requirements 4.5**

  - [x] 6.10 Write fixture import test
    - Run the pipeline on a small Kaikki fixture; assert Dataset_Release content, provenance, manifest counts, and the validation report
    - _Requirements: 18.3, 4.7, 4.12_

- [x] 7. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

- [x] 8. Implement `lexicon_search`
  - [x] 8.1 Implement `SearchEngine` query paths
    - Exact headword, prefix autocomplete, translation match, definition match, Diacritic_Folding via folded columns, multiword expressions as single entries, optional source/target language filters, empty/whitespace query returns `[]` before touching the database
    - Return structured results (entity type, matched field, Stable_Identifier, headword, gloss, Language_Code)
    - No network or external search service
    - _Requirements: 5.1, 5.2, 5.4, 5.5, 5.6, 5.8, 5.9, 5.10, 5.11, 5.13_

  - [x] 8.2 Implement fuzzy suggestions and ranking
    - Trigram candidate set plus bounded Damerau-Levenshtein filter (distance at most 2); exact match first, exact-diacritic above folded-only, then `bm25()`
    - _Requirements: 5.1, 5.3, 5.7_

  - [x] 8.3 Write property test for exact match ranking
    - **Property 12: Exact match outranks non-exact match**
    - **Validates: Requirements 5.1**

  - [x] 8.4 Write property test for prefix search
    - **Property 13: Prefix search returns only matching prefixes**
    - **Validates: Requirements 5.2**

  - [x] 8.5 Write property test for fuzzy edit distance
    - **Property 14: Fuzzy suggestions stay within edit distance 2**
    - **Validates: Requirements 5.3**

  - [x] 8.6 Write property test for diacritic folding
    - **Property 15: Diacritic folding matches both forms**
    - **Validates: Requirements 5.6, 5.7**

  - [x] 8.7 Write property test for result structure
    - **Property 16: Search result structure completeness**
    - **Validates: Requirements 5.9**

  - [x] 8.8 Write property test for empty queries
    - **Property 17: Empty query yields empty results**
    - **Validates: Requirements 5.13**

  - [x] 8.9 Write search unit tests
    - Exact, prefix, fuzzy, translation, definition, diacritic-insensitive, multiword, and language-filter queries against a fixture Knowledge_Database
    - _Requirements: 18.4, 18.1, 5.10_

- [x] 9. Implement `lexicon_interactive_text` (Lookup_Engine)
  - [x] 9.1 Implement English and Vietnamese language strategies
    - English: Unicode word-boundary segmentation plus greedy longest multiword/phrasal-verb/collocation matching
    - Vietnamese: syllable-aware segmentation with longest-match against known multi-syllable headwords
    - Register both in `LanguageStrategyRegistry`
    - _Requirements: 6.1, 6.2, 6.4, 20.2_

  - [x] 9.2 Implement `LookupEngine`
    - `tokenize` via the registered strategy; `lookupToken` resolution order: multiword, exact lemma, inflected form to lemma, not-found
    - Return ambiguity flag with candidates ordered by Lookup_Context relevance; preserve Lookup_Context in every result; support all five context kinds; no AI_Engine calls and no Flutter dependency
    - _Requirements: 6.3, 6.4, 6.5, 6.6, 6.7, 6.8, 6.9, 6.10, 6.11_

  - [x] 9.3 Implement `LookupSession`
    - Immutable stack with `push`, `back`, `isActive`; one active session per page; back on one entry ends the session; open-in-full-page emits a navigation intent with the Stable_Identifier and ends the session; ambiguous entries keep candidate list and selected candidate
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5, 7.6, 7.8_

  - [x] 9.4 Write property test for tokenization
    - **Property 18: Tokenization never uses naive splitting**
    - **Validates: Requirements 6.1, 6.2**

  - [x] 9.5 Write property test for multiword preference
    - **Property 19: Multiword preference**
    - **Validates: Requirements 6.4**

  - [x] 9.6 Write property test for ambiguous lookups
    - **Property 20: Ambiguous lookups are flagged and ordered**
    - **Validates: Requirements 6.5**

  - [x] 9.7 Write property test for lemma resolution
    - **Property 21: Inflected forms resolve to their lemma**
    - **Validates: Requirements 6.6**

  - [x] 9.8 Write property test for context preservation
    - **Property 22: Lookup_Context is preserved**
    - **Validates: Requirements 6.7**

  - [x] 9.9 Write property test for not-found shape
    - **Property 23: Not-found result shape**
    - **Validates: Requirements 6.9**

  - [x] 9.10 Write property test for session round trip
    - **Property 24: Lookup session push/back is a round trip**
    - **Validates: Requirements 7.9**

  - [x] 9.11 Write property test for back navigation semantics
    - **Property 25: Back navigation semantics by stack depth**
    - **Validates: Requirements 7.3, 7.4**

  - [x] 9.12 Write lookup unit tests
    - Tokenisation, ambiguity, lemma resolution, multiword preference, push/back, open-in-full-page intent, session limit
    - _Requirements: 18.5, 18.1, 7.5, 7.6_

- [x] 10. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

- [x] 11. Implement `learning_engine`
  - [x] 11.1 Implement `SrsAlgorithm` and `Sm2Algorithm`
    - `initial()` and `schedule(previous, rating, now)` with `now` as an input; fail resets, pass grows interval, ease factor floored at 1.3, next review strictly after `now`; state stored as JSON with an `algorithm` discriminator
    - _Requirements: 13.2, 13.5, 13.6_

  - [x] 11.2 Implement saved vocabulary, collections, tags, and notes
    - Save by WordSense with upsert on Stable_Identifier; headword and definition snapshot on create; create/rename/delete collections (deleting keeps items); tags and note; remove cascades memberships, tags, note, and hard-deletes the flashcard
    - Depend only on `StableId` and `lexicon_core` types, never on Knowledge_Database tables
    - _Requirements: 12.1, 12.2, 12.3, 12.4, 12.5, 12.6, 12.7, 12.8, 12.9, 12.12, 12.13_

  - [x] 11.3 Implement flashcards and review sessions
    - Create flashcard front/back from the WordSense when enabled; `startReviewSession` returns due cards and persists state `started`; `submitReview` stores new state, next review time, and a review history row
    - _Requirements: 13.1, 13.3, 13.4, 13.7, 13.8, 13.9_

  - [x] 11.4 Implement lookup history
    - Append on completed lookup, newest-first retrieval, delete one entry, clear all, disable-recording preference; stored only in the User_Database
    - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5, 8.6_

  - [x] 11.5 Implement backup export and restore
    - `exportBackup` and `restoreBackup` as a User_Database file copy, restore guarded by the migration path
    - _Requirements: 12.10, 12.11_

  - [x] 11.6 Write property test for idempotent save
    - **Property 33: Saving a WordSense is idempotent on identity**
    - **Validates: Requirements 12.3**

  - [x] 11.7 Write property test for independent sense saving
    - **Property 34: Independent sense-level saving**
    - **Validates: Requirements 12.2**

  - [x] 11.8 Write property test for collection deletion
    - **Property 35: Collection deletion preserves saved items**
    - **Validates: Requirements 12.6**

  - [x] 11.9 Write property test for cascading removal
    - **Property 36: Removing a saved item cascades completely and permanently**
    - **Validates: Requirements 12.9, 12.13**

  - [x] 11.10 Write property test for backup round trip
    - **Property 37: Backup export/restore round trip**
    - **Validates: Requirements 12.11**

  - [x] 11.11 Write property test for SRS purity
    - **Property 38: SRS next review time is a pure function of state, rating, and time**
    - **Validates: Requirements 13.2, 13.3**

  - [x] 11.12 Write property test for due filtering
    - **Property 39: Due flashcard filtering**
    - **Validates: Requirements 13.4**

  - [x] 11.13 Write property test for rating monotonicity
    - **Property 40: Higher rating never schedules earlier**
    - **Validates: Requirements 13.6**

  - [x] 11.14 Write property test for history append and ordering
    - **Property 26: Lookup history append and ordering**
    - **Validates: Requirements 8.1, 8.2**

  - [x] 11.15 Write property test for disabled history
    - **Property 27: History recording respects the disabled flag**
    - **Validates: Requirements 8.5**

  - [x] 11.16 Write property test for history deletion
    - **Property 28: History deletion removes exactly the targeted entries**
    - **Validates: Requirements 8.3, 8.4**

  - [x] 11.17 Write learning unit tests
    - SM-2 worked examples (first review, consecutive passes, fail after passes), review session state, tags/notes, snapshot on create
    - _Requirements: 18.1, 13.2, 13.9, 12.7, 12.8_

- [x] 12. Implement `speech_engine`
  - [x] 12.1 Implement ASR and Pronunciation_Assessor interfaces and provider decision
    - `AsrService` (microphone input, word, sentence, language selection), `TranscriptionResult` with only `text` and `languageCode`, `PronunciationAssessor` and `PronunciationAssessment` fields, no production assessor
    - Pure `chooseAsrProvider(deviceSupports, cloudSupports, hasConsent)` implementing on-device preference, consented cloud fallback, otherwise reject with no data sent
    - _Requirements: 10.1, 10.2, 10.3, 10.4, 10.5, 10.7, 11.3, 11.6, 11.7_

  - [x] 12.2 Implement TTS, consent store, and audio privacy
    - `TtsService` with `speak` and `listVoices`; `TtsProviderChain` (local asset, enabled optional provider, native OS provider) with fallback; voice-not-found error naming the Language_Code; cloud consent check before any data leaves the device
    - `ConsentStore` interface in `speech_engine` and its implementation in `lexicon_data` over `consent_grants` (grant and withdrawal with timestamp and provider name)
    - Discard audio by default; optional local-only retention with per-recording delete
    - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 9.7, 9.8, 9.9, 11.1, 11.2, 11.4, 11.5_

  - [x] 12.3 Write property test for TTS fallback
    - **Property 29: TTS provider fallback order**
    - **Validates: Requirements 9.2, 9.3, 9.4**

  - [x] 12.4 Write property test for ASR results
    - **Property 30: ASR never returns a pronunciation score**
    - **Validates: Requirements 10.3**

  - [x] 12.5 Write property test for ASR provider selection
    - **Property 31: ASR provider selection decision table**
    - **Validates: Requirements 11.3, 11.6, 11.7**

  - [x] 12.6 Write property test for consent gating
    - **Property 32: Consent gates cloud requests**
    - **Validates: Requirements 11.4**

  - [x] 12.7 Write speech unit tests
    - Provider-chain fallback with mock providers, decision table edge cases, consent record persistence, audio discard default
    - _Requirements: 9.3, 11.5, 11.1, 18.1_

- [x] 13. Implement `ai_engine` (interfaces and contract only)
  - [x] 13.1 Implement `AiProviderAdapter`, `AiEngine`, and `AiContent`
    - `generate(request, outputSchema)` validates provider output against a JSON Schema, returns `AiContent` marked AI-generated, unverified, with provider name, model id, timestamp, or an `AiSchemaValidationError` with no content
    - Consent check before any cloud request; no repository method accepts `AiContent`; depends only on `lexicon_core`; no production provider
    - _Requirements: 14.2, 14.3, 14.4, 14.5, 14.6, 14.7, 14.9, 14.10_

  - [x] 13.2 Write property test for AI unverified default
    - **Property 5: AI content defaults to unverified**
    - **Validates: Requirements 2.6, 14.3**

  - [x] 13.3 Write property test for AI schema gate
    - **Property 41: AI schema validation gate**
    - **Validates: Requirements 14.4, 14.5**

- [x] 14. Implement `lexicon_sdk` and system-level tests
  - [x] 14.1 Implement `LexiconSdk` and `LexiconSdkBuilder`
    - Single entry point composing registered capabilities (search, lookup, tts, asr, pronunciation, learning, ai) with availability queries and `CapabilityUnavailableError` results
    - Expose repository, search, lookup, speech, and learning interfaces in `lexicon_core` types only; no Drift types, SQL, or file layouts in the public API; convert exceptions to `Result` at the boundary
    - Expose attribution text for every displayed record and AI content as a distinct type
    - _Requirements: 16.1, 16.2, 16.3, 16.4, 2.5, 10.6, 14.1, 14.7, 14.8, 18.10_

  - [x] 14.2 Write property test for AI isolation
    - **Property 42: AI unavailability leaves other capabilities unaffected**
    - **Validates: Requirements 14.1, 14.8**

  - [x] 14.3 Write offline tests
    - Run search, lookup, native TTS, save, and history with all sockets blocked (`HttpOverrides` that throws); assert no network attempt
    - _Requirements: 18.6, 5.11, 17.4, 14.1_

  - [x] 14.4 Write benchmark suite
    - `benchmark/` using `benchmark_harness` on a generated 100,000-Lexeme fixture for search/autocomplete, lookup, and import; record p95 with device identifier and dataset size in a checked-in log
    - _Requirements: 18.9, 5.12, 6.12_

- [x] 15. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

- [x] 16. Implement `reference_client`
  - [x] 16.1 Build the Reference_Client screens using only the SDK
    - Search screen, Lexeme detail screen (WordSenses, translations, examples, pronunciation, attribution, source and license), Lookup bottom sheet bound to one `LookupSession` (never a second sheet or modal while active)
    - Actions: native TTS playback, save a WordSense to a Collection, view Lookup_History; offline behavior returns no result for absent records
    - _Requirements: 17.1, 17.2, 17.3, 17.4, 17.5, 17.6, 17.7, 7.7_

  - [x] 16.2 Write widget tests for the Reference_Client
    - Single bottom sheet during nested lookups, back navigation, attribution display, no-result offline behavior
    - _Requirements: 7.7, 17.5, 17.7_

- [x] 17. Post-MVP reservations and status evidence
  - [x] 17.1 Write extensibility and reservation tests
    - Add a second language via data only and assert no `lexicon_core` change; register a custom `LanguageStrategy` and confirm the default fallback otherwise; add a stub `ImportAdapter` without touching pipeline stages; add a stub TTS/ASR/AI provider without touching Lookup_Engine or Learning_Engine interfaces
    - Assert `GRAMMAR_LINK` and `MEDIA_LINK` tables exist and accept rows with no grammar curriculum; assert skill progress storage with optional CEFR_Level; assert every writable User_Database table has `id` and `last_modified`
    - _Requirements: 20.1, 20.2, 20.3, 20.4, 20.5, 20.6, 20.7, 15.1, 15.2, 15.3, 15.6_

  - [x] 17.2 Update implementation status with test evidence
    - Fill `docs/implementation-status.md` with each completed requirement and the test file or CI run that proves it
    - _Requirements: 19.8, 18.12_

- [x] 18. Final checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.
- [x] 19. Real-data quality and speed fixes (found with the SDK examples on Dataset_Release 2026.12.08)
  - [x] 19.1 Recognise multiword headwords when tokenizing in the SDK
    - Add a read of every lemma containing a space, per language, to `KnowledgeRepositories` in `lexicon_data`
    - In `LexiconSdkBuilder.openFiles`, pass those lemmas to `registerBuiltInStrategies` as the English and Vietnamese multiword lookups, so "xe đạp" and "look up" stay one token
    - Measure the extra memory and open time on the real release and record them
    - _Requirements: 6.1, 6.2, 6.4_
  - [x] 19.2 Order ambiguous lookups sensibly when context does not decide
    - In `DefaultLookupEngine`, when context relevance ties, rank the lexeme with more senses first, keeping multiword candidates first
    - Add a unit test with tied relevance
    - _Requirements: 6.5_
  - [x] 19.3 Bound translation and definition matches for very common words
    - In `KnowledgeSearchEngine._translations` and `_definitions`, cap the FTS5 candidates before `bm25` ranking so common terms ("người", "interested in") do not score every match; keep exact headword matches first
    - Add a regression test that the exact headword still ranks first under the cap
    - _Requirements: 5.1, 5.8, 5.12_
  - [x] 19.4 Re-measure on the real release and update status
    - Run `/bench` of `packages/lexicon_sdk/example/dictionary_cli.dart` on the 2026.12.08 release before and after, and record the numbers in `docs/implementation-status.md`
    - _Requirements: 5.12, 6.12, 18.9_
- [x] 20. Checkpoint - Ensure all tests pass after the real-data fixes
  - Ensure all tests pass, ask the user if questions arise.
## Notes

- Task 3 is a hard stop. It must be approved by the user when reached, even if approval was given in advance (Requirement 19.9).
- Tasks marked with `*` are optional and can be skipped for a faster MVP. Property tests cover Properties 1 to 43, each in its own sub-task.
- Each task references specific requirements for traceability.
- Checkpoints ensure incremental validation.
- The MVP ships AI and Pronunciation_Assessor as interfaces only.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1"] },
    { "id": 1, "tasks": ["1.2", "2.1"] },
    { "id": 2, "tasks": ["1.3", "1.4", "2.2"] },
    { "id": 3, "tasks": ["3"] },
    { "id": 4, "tasks": ["4.1"] },
    { "id": 5, "tasks": ["4.2", "4.3"] },
    { "id": 6, "tasks": ["4.4", "4.5", "4.6"] },
    { "id": 7, "tasks": ["5.1", "5.2"] },
    { "id": 8, "tasks": ["5.3", "5.4"] },
    { "id": 9, "tasks": ["5.5", "5.6", "5.7"] },
    { "id": 10, "tasks": ["5.8", "5.9", "5.10"] },
    { "id": 11, "tasks": ["6.1"] },
    { "id": 12, "tasks": ["6.2"] },
    { "id": 13, "tasks": ["6.3", "6.4"] },
    { "id": 14, "tasks": ["6.5", "6.6", "6.7", "6.8", "6.9", "6.10"] },
    { "id": 15, "tasks": ["7"] },
    { "id": 16, "tasks": ["8.1"] },
    { "id": 17, "tasks": ["8.2"] },
    { "id": 18, "tasks": ["8.3", "8.4", "8.5", "8.6", "8.7", "8.8", "8.9"] },
    { "id": 19, "tasks": ["9.1"] },
    { "id": 20, "tasks": ["9.2"] },
    { "id": 21, "tasks": ["9.3"] },
    { "id": 22, "tasks": ["9.4", "9.5", "9.6", "9.7", "9.8", "9.9", "9.10", "9.11", "9.12"] },
    { "id": 23, "tasks": ["10"] },
    { "id": 24, "tasks": ["11.1"] },
    { "id": 25, "tasks": ["11.2"] },
    { "id": 26, "tasks": ["11.3"] },
    { "id": 27, "tasks": ["11.4", "11.5"] },
    { "id": 28, "tasks": ["11.6", "11.7", "11.8", "11.9", "11.10", "11.11", "11.12", "11.13", "11.14", "11.15", "11.16", "11.17"] },
    { "id": 29, "tasks": ["12.1"] },
    { "id": 30, "tasks": ["12.2"] },
    { "id": 31, "tasks": ["12.3", "12.4", "12.5", "12.6", "12.7"] },
    { "id": 32, "tasks": ["13.1"] },
    { "id": 33, "tasks": ["13.2", "13.3"] },
    { "id": 34, "tasks": ["14.1"] },
    { "id": 35, "tasks": ["14.2", "14.3", "14.4"] },
    { "id": 36, "tasks": ["15"] },
    { "id": 37, "tasks": ["16.1"] },
    { "id": 38, "tasks": ["16.2"] },
    { "id": 39, "tasks": ["17.1"] },
    { "id": 40, "tasks": ["17.2"] },
    { "id": 41, "tasks": ["18"] },
    { "id": 42, "tasks": ["19.1", "19.2", "19.3"] },
    { "id": 43, "tasks": ["19.4"] },
    { "id": 44, "tasks": ["20"] }
  ]
}
```
