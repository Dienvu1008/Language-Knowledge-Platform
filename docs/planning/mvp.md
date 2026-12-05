# MVP Tasks

Category: MVP. Starts only after the architecture review gate (F-3) is approved. Common definition of done is in [README.md](README.md). Sub-task numbers refer to `.kiro/specs/language-knowledge-platform/tasks.md`.

## MVP-4 `lexicon_core` domain model

- **Identifier**: 4 (4.1 to 4.6)
- **Objective**: Provide the language-independent domain model, result and error types, and strategy registry.
- **Scope**: Value types, `Result`, `LkpError`, `LkpLogger`, entities, provenance types, repository interfaces, `LanguageStrategy`, registry, default Unicode strategy. No implementations of repositories, no Flutter.
- **Dependencies**: F-3.
- **Deliverables**: `lexicon_core` library, unit tests, Properties 1 and 2.
- **Acceptance criteria**: Translation links exactly one of sense or lexeme. AI-generated records are never human-verified by construction. No language pair or Flutter reference.
- **Tests**: Properties 1, 2; unit tests for required fields, Language_Code validation, registry fallback, `Result`.
- **Risks**: Model mistakes are costly later; schema and SDK depend on it.
- **Definition of done**: Tests pass and package has no forbidden dependencies.
- **Requirements**: 1.1 to 1.12, 2.1, 2.2, 2.6, 15.5, 18.1, 18.10, 18.11, 20.2, 20.3

## MVP-5 `lexicon_data` storage, migrations, release swap

- **Identifier**: 5 (5.1 to 5.10)
- **Objective**: Persist the two databases, migrate the User_Database safely, and replace Dataset_Releases without losing user data.
- **Scope**: Drift schemas for both databases, repository implementations, `UserDatabaseMigrator`, `KnowledgeDatabaseInstaller`, `OrphanResolver`.
- **Dependencies**: MVP-4.
- **Deliverables**: Schema files, repositories, migrator, installer, schema snapshots, tests, Properties 6, 7, 8.
- **Acceptance criteria**: Knowledge_Database opens read-only. Failed migration leaves the file unchanged. Failed release verification keeps the prior release. Orphaned items keep their snapshot.
- **Tests**: Properties 6, 7, 8; migration tests from each prior schema; integration tests on real SQLite.
- **Risks**: Drift/FTS5 support differences across platforms; non-atomic rename on some file systems.
- **Definition of done**: All listed tests pass.
- **Requirements**: 1.4, 1.5, 2.1, 2.3, 3.1 to 3.11, 13.9, 15.1, 15.2, 15.4, 16.2, 18.2, 18.7, 18.8, 20.6, 20.7

## MVP-6 `import_pipeline` first Dataset_Release

- **Identifier**: 6 (6.1 to 6.10)
- **Objective**: Produce the English-Vietnamese Dataset_Release from a licensed source.
- **Scope**: Seven ordered stages, `ImportAdapter`, license gate, Kaikki/Wiktextract adapter, Publish stage, CLI. Excludes other adapters.
- **Dependencies**: MVP-4, MVP-5.
- **Deliverables**: Pipeline, adapter, `bin/import.dart`, release `.sqlite` and `release_manifest.json`, Properties 3, 4, 9, 10, 11, fixture import test.
- **Acceptance criteria**: Missing license rejects the source and emits no records. Output is deterministic. Violating records are excluded and reported.
- **Tests**: Properties 3, 4, 9, 10, 11; fixture import test.
- **Risks**: Source data quality and size; attribution text incomplete; nondeterministic ordering.
- **Definition of done**: Fixture release has correct manifest counts and provenance on every record.
- **Requirements**: 2.1 to 2.4, 4.1 to 4.14, 3.10, 18.3, 20.4

## MVP-8 `lexicon_search`

- **Identifier**: 8 (8.1 to 8.9)
- **Objective**: Offline dictionary search with ranking, fuzzy suggestions, and diacritic folding.
- **Scope**: Exact, prefix, translation, definition, multiword, language filters, trigram plus bounded edit distance.
- **Dependencies**: MVP-5, MVP-6.
- **Deliverables**: `SearchEngine`, Properties 12 to 17, unit tests.
- **Acceptance criteria**: Exact outranks non-exact. Suggestions within edit distance 2. Empty query returns `[]` without touching the database. p95 autocomplete at most 100 ms on 100,000 Lexemes.
- **Tests**: Properties 12 to 17; unit tests on fixture Knowledge_Database; benchmark (MVP-14.4).
- **Risks**: Fuzzy search latency; ranking quality for Vietnamese diacritics.
- **Definition of done**: Tests pass; benchmark log recorded.
- **Requirements**: 5.1 to 5.13, 18.1, 18.4

## MVP-9 `lexicon_interactive_text` Lookup_Engine

- **Identifier**: 9 (9.1 to 9.12)
- **Objective**: Look up any token in rendered text and support nested lookups in a single session.
- **Scope**: English and Vietnamese strategies, `LookupEngine`, `LookupSession`. No AI calls, no Flutter.
- **Dependencies**: MVP-4, MVP-8.
- **Deliverables**: Strategies, engine, session, Properties 18 to 25, unit tests.
- **Acceptance criteria**: No whitespace or substring splitting. Multiword entries preferred. Ambiguity flagged and ordered. Context preserved. Back on a single entry ends the session.
- **Tests**: Properties 18 to 25; unit tests.
- **Risks**: Vietnamese segmentation accuracy; lemma resolution gaps.
- **Definition of done**: Tests pass; lookup p95 benchmark recorded.
- **Requirements**: 6.1 to 6.12, 7.1 to 7.9, 18.5, 20.2

## MVP-11 `learning_engine`

- **Identifier**: 11 (11.1 to 11.17)
- **Objective**: Saved vocabulary, collections, flashcards with SM-2, lookup history, and backup.
- **Scope**: `SrsAlgorithm`, `Sm2Algorithm`, saved items, collections, tags, notes, flashcards, review sessions, history, backup export and restore.
- **Dependencies**: MVP-4, MVP-5.
- **Deliverables**: Engine, Properties 26 to 28 and 33 to 40, unit tests.
- **Acceptance criteria**: Save is idempotent on identity. Removal cascades and hard-deletes the flashcard. SRS is a pure function of state, rating, and time. Backup round trips.
- **Tests**: Properties 26 to 28, 33 to 40; SM-2 worked examples.
- **Risks**: Time handling and clock injection; backup during open connections.
- **Definition of done**: Tests pass; no dependency on Knowledge_Database tables.
- **Requirements**: 8.1 to 8.6, 12.1 to 12.13, 13.1 to 13.9, 18.1

## MVP-12 `speech_engine`

- **Identifier**: 12 (12.1 to 12.7)
- **Objective**: TTS with provider fallback, ASR interface, and consent-gated cloud use.
- **Scope**: `AsrService`, `PronunciationAssessor` interface, `TtsService`, `TtsProviderChain`, `chooseAsrProvider`, `ConsentStore` and its implementation in `lexicon_data`. No production assessor.
- **Dependencies**: MVP-4, MVP-5.
- **Deliverables**: Interfaces, chain, decision function, consent persistence, Properties 29 to 32, unit tests.
- **Acceptance criteria**: Fallback order local asset, optional provider, native. ASR returns text and language only. No data leaves the device without consent. Audio discarded by default.
- **Tests**: Properties 29 to 32; unit tests with mock providers.
- **Risks**: Platform TTS voice availability varies.
- **Definition of done**: Tests pass.
- **Requirements**: 9.1 to 9.9, 10.1 to 10.7, 11.1 to 11.7, 18.1

## MVP-13 `ai_engine` interfaces and contract

- **Identifier**: 13 (13.1 to 13.3)
- **Objective**: Define the AI adapter contract so content is validated and always unverified.
- **Scope**: `AiProviderAdapter`, `AiEngine`, `AiContent`, schema validation, consent check. No production provider.
- **Dependencies**: MVP-4.
- **Deliverables**: Interfaces, Properties 5 and 41.
- **Acceptance criteria**: Invalid output yields `AiSchemaValidationError` with no content. No repository accepts `AiContent`.
- **Tests**: Properties 5, 41.
- **Risks**: Schema validation library choice.
- **Definition of done**: Tests pass; package depends only on `lexicon_core`.
- **Requirements**: 2.6, 14.1 to 14.10

## MVP-14 `lexicon_sdk` and system-level tests

- **Identifier**: 14 (14.1 to 14.4)
- **Objective**: One entry point exposing all capabilities with stable public types.
- **Scope**: `LexiconSdk`, `LexiconSdkBuilder`, availability queries, attribution, offline tests, benchmark suite.
- **Dependencies**: MVP-8, MVP-9, MVP-11, MVP-12, MVP-13.
- **Deliverables**: SDK, Property 42, offline tests, `benchmark/` and a checked-in p95 log.
- **Acceptance criteria**: No Drift types or SQL in the public API. Unregistered capability returns `CapabilityUnavailableError`. AI unavailability affects nothing else. No network attempt when offline.
- **Tests**: Property 42; offline tests with blocked sockets; benchmarks.
- **Risks**: Leaky abstractions; benchmark device variance.
- **Definition of done**: Tests pass; benchmark log records device and dataset size.
- **Requirements**: 2.5, 5.12, 6.12, 10.6, 14.1, 14.7, 14.8, 16.1 to 16.4, 17.4, 18.6, 18.9, 18.10

## MVP-16 `reference_client`

- **Identifier**: 16 (16.1, 16.2)
- **Objective**: Demonstrate the SDK with search, detail, and lookup screens.
- **Scope**: Search screen, Lexeme detail, lookup bottom sheet bound to one `LookupSession`, native TTS, save to Collection, history.
- **Dependencies**: MVP-14.
- **Deliverables**: Flutter app using only the SDK, widget tests.
- **Acceptance criteria**: Never more than one sheet during nested lookups. Attribution, source, and license shown. Absent records yield no result offline.
- **Tests**: Widget tests.
- **Risks**: UI code reaching around the SDK.
- **Definition of done**: Widget tests pass; layering check passes.
- **Requirements**: 7.7, 17.1 to 17.7

## MVP-17 Extensibility tests and status evidence

- **Identifier**: 17 (17.1, 17.2)
- **Objective**: Prove the reserved extension points work and record evidence.
- **Scope**: Second language by data only, custom strategy, stub adapter and providers, `GRAMMAR_LINK` and `MEDIA_LINK`, skill progress, `id` and `last_modified` on writable tables; update `implementation-status.md`.
- **Dependencies**: MVP-4 through MVP-16.
- **Deliverables**: Reservation tests; filled status table.
- **Acceptance criteria**: No `lexicon_core` change needed for any extension. Every completed item cites a test file or CI run.
- **Tests**: Reservation tests.
- **Risks**: Status document overstates completion.
- **Definition of done**: All rows marked complete have evidence.
- **Requirements**: 15.1, 15.2, 15.3, 15.6, 18.12, 19.8, 20.1 to 20.7
