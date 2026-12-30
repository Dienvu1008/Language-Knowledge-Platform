# Implementation Status

An item is reported complete only when this table cites test evidence for it: a test file path or a CI run link (Requirement 19.8, 18.12). Planned items are described in [planning/](planning/README.md).

## Verification basis

- **Local full-suite run, 2026-12-05** (Windows 11, Dart 3.13.2): `dart test` in every package that has a `test/` directory, `flutter test` in `reference_client`, and `dart test test` at the repository root. All passed: ai_engine 15, import_pipeline 35, learning_engine 65, lexicon_core 49, lexicon_data 29, lexicon_interactive_text 54, lexicon_sdk 15, lexicon_search 51, reference_client 6, speech_engine 51, root layering check 3.
- **GitHub CI, run #12, 2026-12-10** ([48458516910](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48458516910)) on commit `97f3824` ("spec: mark checkpoint 20 complete"): workflow `.github/workflows/ci.yml`, jobs `full-suite` and `phase-gate`, conclusion `success`. The job runs the layering check, `dart analyze --fatal-infos`, every package's tests, `flutter test` in `reference_client`, and the benchmark smoke run. Since 2026-12-21 a `build` job also builds the Reference_Client for linux, apk, windows, macos and ios, and `phase-gate` needs both jobs; ruleset 29765676 requires `phase-gate` on `main`.
- **Architecture review gate (19.6, 19.7, 19.9)** was approved by the user in-session at task 3 (recorded as complete in `.kiro/specs/language-knowledge-platform/tasks.md`). There is no separate written approval artifact in the repository.
- **Benchmarks** ran on one device (Windows 11 Pro, Intel 12 logical processors) against a 100,000-Lexeme generated fixture. Results are in `packages/lexicon_sdk/benchmark/results/search_lookup_100k.md` and `packages/import_pipeline/benchmark/results/import_100k.md`.
- Paths below are relative to the repository root. `P/` abbreviates `packages/`.

## Evidence

Status values: `complete` (cited tests exist and passed in the local run), `partial` (evidence covers part; the gap is stated), `doc-only` (no automated test applies; the cited document is the deliverable), `n/a` (not applicable by the requirement's own terms), `blocked`.

### Requirement 1: Multilingual lexical model

| Criteria | Status | Evidence |
|---|---|---|
| 1.1, 1.6, 1.7, 1.8 entities and required fields | complete | `P/lexicon_core/test/entities_test.dart`, `P/lexicon_core/test/core_unit_test.dart` |
| 1.2 Lexeme owns senses | complete | `P/lexicon_core/test/property_lexeme_sense_ownership_test.dart` |
| 1.3 Language_Code | complete | `P/lexicon_core/test/core_unit_test.dart` (LanguageCode group), `P/lexicon_core/test/value_types_test.dart` |
| 1.4, 1.5 translation linking | complete | `P/lexicon_core/test/property_translation_linking_test.dart`, `P/lexicon_core/test/core_unit_test.dart` |
| 1.9, 1.10 relation types and form kinds | complete | `P/lexicon_data/test/schema_constraints_test.dart`: every required relation type and form kind exists, and each one is stored in and read back from a Knowledge_Database |
| 1.11, 1.12 no language pair, no Flutter | complete | Layering check `test/check_layering_property_test.dart` and `tool/check_layering.dart` cover the Flutter dependency; `P/lexicon_sdk/test/extensibility_test.dart` exercises fr and de through the same core. No test scans core source for a language pair literal |

### Requirement 2: Data provenance

| Criteria | Status | Evidence |
|---|---|---|
| 2.1, 2.2 provenance on every record | complete | `P/import_pipeline/test/property_provenance_presence_test.dart`, `P/import_pipeline/test/fixture_import_test.dart` |
| 2.3 update history | complete | `P/import_pipeline/test/stages_test.dart` ("update history is appended only when a record changes") |
| 2.4 missing license rejected | complete | `P/import_pipeline/test/property_missing_license_test.dart`, `P/import_pipeline/test/kaikki_adapter_test.dart` |
| 2.5 attribution exposed through SDK | complete | `P/lexicon_sdk/test/lexicon_sdk_test.dart` ("exposes record attribution and distinct AI attribution") |
| 2.6 AI-generated never human-verified by default | partial | `P/lexicon_core/test/entities_test.dart`, `P/ai_engine/test/property_ai_unverified_test.dart` cover construction. There is no human-review workflow to test |

### Requirement 3: Separation of shared and user data

| Criteria | Status | Evidence |
|---|---|---|
| 3.1 two files | complete | `P/lexicon_sdk/test/lexicon_sdk_test.dart` (file databases), `P/lexicon_data/test/repository_integration_test.dart` |
| 3.2 Knowledge_Database read-only | complete | `P/lexicon_data/test/knowledge_schema_test.dart` ("read-only open rejects writes") |
| 3.3 independent versioning | complete | `P/lexicon_data/test/user_database_migrator_test.dart`, `P/lexicon_data/test/knowledge_schema_test.dart` |
| 3.4, 3.5 ordered migrations before serving | complete | `P/lexicon_data/test/user_database_migrator_test.dart`, `P/lexicon_data/test/user_database_schema_migration_test.dart` |
| 3.6 failed migration leaves DB unchanged | complete | `P/lexicon_data/test/property_migration_all_or_nothing_test.dart` |
| 3.7 no cross-database FKs | complete | `P/lexicon_data/test/schema_constraints_test.dart` ("no foreign key points into the other database") reads `PRAGMA foreign_key_list` of every table of both schemas; learning tests use stable ids only (`P/learning_engine/test/saved_vocabulary_test.dart`) |
| 3.8, 3.9, 3.10 release swap, orphaning, remap | complete | `P/lexicon_data/test/property_release_swap_test.dart`, `P/lexicon_data/test/knowledge_database_installer_test.dart` |
| 3.11 failed verification keeps previous release | complete | `P/lexicon_data/test/property_rejected_release_test.dart`, `P/lexicon_data/test/knowledge_database_installer_test.dart` ("checksum mismatch keeps previous release") |

### Requirement 4: Import pipeline

| Criteria | Status | Evidence |
|---|---|---|
| 4.1 stage order | complete | `P/import_pipeline/test/pipeline_skeleton_test.dart` |
| 4.2 common adapter interface | complete | `P/import_pipeline/test/kaikki_adapter_test.dart`, `P/import_pipeline/test/extensibility_adapter_test.dart` |
| 4.3 provenance attached | complete | `P/import_pipeline/test/property_provenance_presence_test.dart` |
| 4.4 validation exclusion and report | complete | `P/import_pipeline/test/property_validation_exclusion_test.dart`, `P/import_pipeline/test/stages_test.dart` |
| 4.5 NFC | complete | `P/import_pipeline/test/property_nfc_normalization_test.dart` |
| 4.6 separate Enrich stage | complete | `P/import_pipeline/test/stages_test.dart` ("Enrich adds folded text and deterministic ids with its own provenance") |
| 4.7 immutable release, checksum, counts | complete | `P/import_pipeline/test/publish_test.dart` |
| 4.8 CLI without Flutter | complete | `P/import_pipeline/test/fixture_import_test.dart` (`runImportCli`), entry point `P/import_pipeline/bin/import.dart` |
| 4.9 determinism | complete | `P/import_pipeline/test/property_import_determinism_test.dart`, `P/import_pipeline/test/publish_test.dart` |
| 4.10, 4.11 source assessment and license documentation | doc-only | `docs/data-sources-and-licensing.md` |
| 4.12 import at least one source to produce the English-Vietnamese MVP release | complete | Dataset_Release 2026.12.08, published as GitHub release `data-2026.12.08`: built from the Kaikki English, Vietnamese and viwiktionary dumps with lexemes merged across sources; 1,563,456 lexemes, 2,083,110 senses, 0 records excluded. Notes, counts and checksums: `docs/releases/2026.12.08.md`; build config: `docs/releases/2026.12.08.build.json`. Tests: `P/import_pipeline/test/streaming_pipeline_test.dart`, `P/import_pipeline/test/lexeme_merge_test.dart`, `P/import_pipeline/test/kaikki_options_test.dart` |
| 4.13, 4.14 incomplete license refuses import, no release | complete | `P/import_pipeline/test/property_missing_license_test.dart`, `P/import_pipeline/test/fixture_import_test.dart` ("a missing license is rejected and no records are published") |

### Requirement 5: Dictionary search

| Criteria | Status | Evidence |
|---|---|---|
| 5.1 exact ranks first | complete | `P/lexicon_search/test/property_exact_ranking_test.dart` |
| 5.2 prefix autocomplete | complete | `P/lexicon_search/test/property_prefix_search_test.dart` |
| 5.3 fuzzy within distance 2 | complete | `P/lexicon_search/test/property_fuzzy_distance_test.dart`, `P/lexicon_search/test/fuzzy_test.dart` |
| 5.4, 5.5 translation and definition match | complete | `P/lexicon_search/test/search_unit_test.dart`, `P/lexicon_search/test/search_engine_test.dart` |
| 5.6, 5.7 diacritic folding and exact-diacritic first | complete | `P/lexicon_search/test/property_diacritic_folding_test.dart`, `P/lexicon_search/test/search_unit_test.dart` |
| 5.8 multiword | complete | `P/lexicon_search/test/search_unit_test.dart` (multiword group) |
| 5.9 structured results | complete | `P/lexicon_search/test/property_result_structure_test.dart` |
| 5.10 language filters | complete | `P/lexicon_search/test/search_unit_test.dart` (language filters group) |
| 5.11 offline | complete | `P/lexicon_sdk/test/offline_test.dart` |
| 5.12 100k Lexemes, 100 ms p95 | complete (benchmark) | `P/lexicon_sdk/benchmark/results/search_lookup_100k.md`: search p95 13.5 ms, autocomplete p95 20.5 ms. On a phone with the real 2026.12.18 packs (Galaxy Note10+, `P/reference_client/benchmark/results/device_sm-n975f_2026.12.18.md`): autocomplete p95 ≤ 3.5 ms. Before the fixes of release-readiness task 6.4 and 6.5 en was 429 ms and de 397 ms, with "the" at 759 ms; now the slowest en input is 69 ms and de 79 ms (search p95 en 57 ms, de 72 ms, vi 28 ms, zh 11 ms). The 100k fixture result is from one desktop only; not an automated pass/fail test. CI runs only the smoke benchmark `tool/benchmark_smoke.dart`. On the real 1.6M-lexeme release (SSD, warm): search median 15 ms, max 114 ms over 17 queries; autocomplete max 3 ms (`docs/releases/2026.12.08.md`). Regression tests for the fixes this needed: `P/lexicon_search/test/search_real_data_regression_test.dart`, `P/lexicon_search/test/search_folded_collision_test.dart`. Task 19.3 (FTS ranking before joins, no trigram step for phrases): "người" ~460 -> 44 ms, "interested in" 299 -> 26 ms; `dictionary_cli.dart` `/bench` warm pass, 75 searches: median 7.1 ms, p95 79.8 ms, max 261 ms (before the fixes, first run: median 33.8 ms, p95 558 ms, max 8,644 ms). Test: `P/lexicon_search/test/search_common_terms_test.dart` |
| 5.13 empty query | complete | `P/lexicon_search/test/property_empty_query_test.dart` |

### Requirement 6: Interactive lookup

| Criteria | Status | Evidence |
|---|---|---|
| 6.1, 6.2 tokenisation | complete | `P/lexicon_interactive_text/test/property_tokenization_test.dart`, `P/lexicon_interactive_text/test/lookup_unit_test.dart`, `P/lexicon_interactive_text/test/language_strategies_test.dart` |
| 6.3 `lookupToken` | complete | `P/lexicon_interactive_text/test/lookup_engine_test.dart` |
| 6.4 multiword first | complete | `P/lexicon_interactive_text/test/property_multiword_preference_test.dart`; in the SDK the release's multiword headwords feed the tokenizers (task 19.1, `P/lexicon_sdk/test/multiword_tokenize_test.dart`): "xe đạp", "buổi sáng", "look up", "give up" stay one token on the 2026.12.08 release, at the cost of ~1.1-1.3 s extra open time and 90-175 MB extra RSS (327,207 English and 44,109 Vietnamese expressions, filtered to the tokenizers' 6 and 4 word limits); `openFiles(loadMultiwordHeadwords: false)` turns it off |
| 6.5 ambiguity | complete | `P/lexicon_interactive_text/test/property_ambiguous_lookup_test.dart`; ties in context relevance put the lexeme with more senses first (task 19.2, `P/lexicon_interactive_text/test/lookup_sense_count_test.dart`), and function words do not count as context (`P/lexicon_interactive_text/test/lookup_stop_words_test.dart`) |
| 6.6 lemma resolution | complete | `P/lexicon_interactive_text/test/property_lemma_resolution_test.dart` |
| 6.7, 6.8 context preserved, five kinds | complete | `P/lexicon_interactive_text/test/property_context_preservation_test.dart` |
| 6.9 not found | complete | `P/lexicon_interactive_text/test/property_not_found_test.dart` |
| 6.10 no AI invoked | complete | `P/lexicon_sdk/test/property_ai_isolation_test.dart` |
| 6.11 no Flutter | complete | `test/check_layering_property_test.dart`, `tool/check_layering.dart` |
| 6.12 100k Lexemes, 50 ms p95 | complete (benchmark) | `P/lexicon_sdk/benchmark/results/search_lookup_100k.md`: lookup p95 0.294 ms. Galaxy Note10+ with the real packs: lookup p95 en 20 ms, vi 12 ms, zh 24 ms, **de 51.9 ms (missed by 2 ms; the separable particle "mit" takes 57 ms, 3 of the 48 samples)**. Real 2026.12.08 release, `/bench` warm pass: lookup median 2.3 ms, p95 5.5 ms over 57 calls |
| 6.13 latency target applies only at exactly 100,000 Lexemes | n/a | Scoping clause with no behavior to test. The benchmark uses exactly 100,000 Lexemes |

### Requirement 7: Lookup session

| Criteria | Status | Evidence |
|---|---|---|
| 7.1, 7.2, 7.3, 7.4 start, push, back, end | complete | `P/lexicon_interactive_text/test/lookup_session_test.dart`, `P/lexicon_interactive_text/test/property_back_navigation_test.dart`, `P/lexicon_interactive_text/test/lookup_unit_test.dart` |
| 7.5 open in full page | complete | `P/lexicon_interactive_text/test/lookup_unit_test.dart` (session and controller groups) |
| 7.6 one session per page | complete | `P/lexicon_interactive_text/test/lookup_unit_test.dart` ("ending one page does not affect another; one session per page") |
| 7.7 one bottom sheet | complete | `P/reference_client/test/reference_client_test.dart` ("nested lookups reuse one bottom sheet and back pops entries") |
| 7.8 ambiguous candidates in entry | complete | `P/lexicon_interactive_text/test/property_ambiguous_lookup_test.dart`, `P/lexicon_interactive_text/test/lookup_unit_test.dart` |
| 7.9 push/back round trip | complete | `P/lexicon_interactive_text/test/property_session_round_trip_test.dart` |

### Requirement 8: Lookup history

| Criteria | Status | Evidence |
|---|---|---|
| 8.1, 8.2 append, newest first | complete | `P/learning_engine/test/property_history_append_test.dart`, `P/learning_engine/test/lookup_history_test.dart` |
| 8.3, 8.4 delete, clear | complete | `P/learning_engine/test/property_history_deletion_test.dart` |
| 8.5 disabled recording | complete | `P/learning_engine/test/property_disabled_history_test.dart` |
| 8.6 stored only in User_Database | partial | `P/learning_engine/test/lookup_history_test.dart` uses the User_Database store; no test checks that no other store receives entries |

### Requirement 9: Text-to-speech

| Criteria | Status | Evidence |
|---|---|---|
| 9.1 native provider needs no network | partial | The chain and fallback are tested with fakes. The OS-backed provider is `P/reference_client/lib/src/native_tts_provider.dart`; no test drives a real OS voice |
| 9.2, 9.3 provider order and fallback | complete | `P/speech_engine/test/property_tts_fallback_test.dart`, `P/speech_engine/test/speech_unit_test.dart` |
| 9.4 voice error names Language_Code | complete | `P/speech_engine/test/tts_consent_privacy_test.dart` ("voice-not-found error names the Language_Code") |
| 9.5, 9.6, 9.7 parameters, voice listing, word and sentence | complete | `P/speech_engine/test/speech_unit_test.dart`, `P/speech_engine/test/tts_consent_privacy_test.dart` |
| 9.8 cloud TTS needs consent | complete | `P/speech_engine/test/property_consent_gating_test.dart`, `P/speech_engine/test/tts_consent_privacy_test.dart` |
| 9.9 TTS independent of ASR and assessor | complete | `test/check_layering_property_test.dart`; `P/lexicon_sdk/test/extensibility_test.dart` |

### Requirement 10: Speech recognition boundary

| Criteria | Status | Evidence |
|---|---|---|
| 10.1 separate interfaces | partial | `P/speech_engine/lib/speech_engine.dart` defines both. They share one package with separate modules, which the requirement allows; no test asserts the separation |
| 10.2, 10.3 ASR operations and result without scores | complete | `P/speech_engine/test/asr_test.dart`, `P/speech_engine/test/property_asr_results_test.dart` |
| 10.4, 10.5 assessor result fields, no score from confidence | partial | Result fields are defined in `P/speech_engine/lib/speech_engine.dart`; there is no assessor implementation, so 10.5 holds by construction and has no test |
| 10.6 assessor capability unavailable | complete | `P/lexicon_sdk/test/lexicon_sdk_test.dart`, `P/lexicon_sdk/test/extensibility_test.dart` ("a pronunciation assessor stays optional") |
| 10.7 interfaces only | doc-only | `docs/speech-engine.md`; no production assessor exists in the repository |

### Requirement 11: Speech privacy

| Criteria | Status | Evidence |
|---|---|---|
| 11.1 audio discarded by default | complete | `P/speech_engine/test/tts_consent_privacy_test.dart`, `P/speech_engine/test/speech_unit_test.dart` (audio discard group) |
| 11.2 retention local and deletable | complete | `P/speech_engine/test/tts_consent_privacy_test.dart`, `P/speech_engine/test/speech_unit_test.dart` |
| 11.3 prefer on-device | complete | `P/speech_engine/test/property_asr_provider_selection_test.dart`, `P/speech_engine/test/asr_test.dart` |
| 11.4 no consent, no data | complete | `P/speech_engine/test/property_consent_gating_test.dart` |
| 11.5 consent recorded with timestamp and provider | complete | `P/lexicon_data/test/drift_consent_store_test.dart`, `P/speech_engine/test/speech_unit_test.dart` |
| 11.6, 11.7 ASR fallback and rejection | complete | `P/speech_engine/test/property_asr_provider_selection_test.dart`, `P/speech_engine/test/speech_unit_test.dart` (ASR decision table) |

### Requirement 12: Saved vocabulary and collections

| Criteria | Status | Evidence |
|---|---|---|
| 12.1, 12.8 save with snapshot | complete | `P/learning_engine/test/saved_vocabulary_test.dart`, `P/learning_engine/test/learning_unit_test.dart` |
| 12.2 sense-level saving | complete | `P/learning_engine/test/property_independent_sense_saving_test.dart` |
| 12.3 idempotent save | complete | `P/learning_engine/test/property_idempotent_save_test.dart` |
| 12.4, 12.5 collections | complete | `P/learning_engine/test/saved_vocabulary_test.dart` |
| 12.6 collection deletion keeps items | complete | `P/learning_engine/test/property_collection_deletion_test.dart` |
| 12.7 tags and note | complete | `P/learning_engine/test/learning_unit_test.dart` |
| 12.9, 12.13 removal cascades, flashcard deleted | complete | `P/learning_engine/test/property_cascading_removal_test.dart` |
| 12.10, 12.11 backup and restore round trip | complete | `P/learning_engine/test/property_backup_round_trip_test.dart`, `P/learning_engine/test/backup_test.dart` |
| 12.12 no Knowledge_Database schema reference | complete | `test/dependency_policy_test.dart` (root) fails if `learning_engine/lib` names `KnowledgeDatabase` or `knowledge_database`. Learning tests use `P/learning_engine/test/saved_vocabulary_test.dart` with a stubbed lexeme repository |

### Requirement 13: Flashcards and SRS

| Criteria | Status | Evidence |
|---|---|---|
| 13.1 flashcard from sense | complete | `P/learning_engine/test/flashcards_test.dart` |
| 13.2, 13.3 pure schedule, state stored | complete | `P/learning_engine/test/property_srs_purity_test.dart`, `P/learning_engine/test/sm2_algorithm_test.dart` |
| 13.4 due filtering | complete | `P/learning_engine/test/property_due_filtering_test.dart` |
| 13.5 time as input | complete | `P/learning_engine/test/property_srs_purity_test.dart` |
| 13.6 rating monotonicity | complete | `P/learning_engine/test/property_rating_monotonicity_test.dart` |
| 13.7, 13.9 start session, started state | complete | `P/learning_engine/test/learning_unit_test.dart` (session tests), `P/learning_engine/test/flashcards_test.dart` |
| 13.8 review history | complete | `P/learning_engine/test/flashcards_test.dart` |

### Requirement 14: AI boundaries

| Criteria | Status | Evidence |
|---|---|---|
| 14.1 core features without AI | complete | `P/lexicon_sdk/test/property_ai_isolation_test.dart`, `P/lexicon_sdk/test/lexicon_sdk_test.dart` |
| 14.2 adapter interface | complete | `P/ai_engine/test/ai_engine_test.dart`, `P/lexicon_sdk/test/extensibility_test.dart` |
| 14.3 AI metadata and unverified | complete | `P/ai_engine/test/ai_engine_test.dart`, `P/ai_engine/test/property_ai_unverified_test.dart` |
| 14.4, 14.5 schema validation, error with no content | complete | `P/ai_engine/test/property_ai_schema_gate_test.dart`, `P/ai_engine/test/ai_engine_test.dart` |
| 14.6 no write to Knowledge_Database | partial | `ai_engine` depends only on `lexicon_core` (see `P/ai_engine/pubspec.yaml`); `P/lexicon_sdk/test/property_ai_isolation_test.dart` checks isolation. No test inspects the database after an AI call beyond that |
| 14.7 distinct type | complete | `P/lexicon_sdk/test/lexicon_sdk_test.dart` ("exposes record attribution and distinct AI attribution") |
| 14.8 unavailable result | complete | `P/lexicon_sdk/test/lexicon_sdk_test.dart` ("unavailable capabilities return CapabilityUnavailableError") |
| 14.9 cloud AI consent | complete | `P/ai_engine/test/ai_engine_test.dart`, `P/lexicon_sdk/test/lexicon_sdk_test.dart` (consent adapted from store) |
| 14.10 interfaces only | doc-only | `docs/ai-engine.md`, `docs/adr/0005-ai-adapter-only-mvp.md` |

### Requirement 15: Grammar and media integration points

| Criteria | Status | Evidence |
|---|---|---|
| 15.1, 15.2 link tables reserved | complete | `P/lexicon_data/test/reservation_schema_test.dart` |
| 15.3 grammar domain as a separate package | partial | Only the design exists (`docs/grammar-integration.md`) and the reserved link tables. No grammar package exists in `packages/` |
| 15.4 MediaAsset fields | complete | `P/lexicon_core/test/core_unit_test.dart` ("MediaAsset requires type, license and source reference"), `P/lexicon_data/test/reservation_schema_test.dart` |
| 15.5 media optional | partial | Lexeme and WordSense are constructed without media in all tests; no dedicated assertion |
| 15.6 no grammar curriculum | doc-only | `docs/grammar-integration.md`, `docs/planning/future.md`; no grammar lessons in `packages/` |
| 15.7 grammar integration documented | doc-only | `docs/grammar-integration.md` |

### Requirement 16: SDK and package boundaries

| Criteria | Status | Evidence |
|---|---|---|
| 16.1, 16.3, 16.4 SDK interfaces, single entry point, capability query | complete | `P/lexicon_sdk/test/lexicon_sdk_test.dart` ("registered capabilities are available; unregistered are not") |
| 16.2 no Drift types in public API | complete | `P/lexicon_sdk/test/public_api_test.dart`: the entry library exports no Drift or sqlite3 library, every package export other than `lexicon_core` has a `show` list without database, table, row or companion names, and `lexicon_core` has no Drift dependency |
| 16.5, 16.6, 16.7 dependency direction, no cycles, no app dependency | complete | `test/check_layering_property_test.dart`, `tool/check_layering.dart` |
| 16.8 automated check fails the build | complete | The check and its property test exist, and CI runs `dart run tool/check_layering.dart` as a step of `full-suite` (green in [run #12](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48458516910) and every run since). Repository ruleset 29765676 requires `phase-gate` on `main` (checked 2026-12-21 through `GET /repos/.../rules/branches/main`); the owner can bypass it for direct pushes, which GitHub reports on each push |
| 16.9 no Flutter UI in core, search, lookup, learning | complete | `test/check_layering_property_test.dart` |
| 16.10 public interface and semver documented | doc-only | `docs/sdk-design.md`, `docs/package-architecture.md` |

### Requirement 17: Reference client

| Criteria | Status | Evidence |
|---|---|---|
| 17.1 only through SDK | complete | `test/dependency_policy_test.dart` (root): the Reference_Client depends on `flutter`, `lexicon_sdk` and `flutter_tts` only, and its `lib/` imports no other package |
| 17.2 search, detail, lookup sheet | partial | Lookup sheet and detail attribution: `P/reference_client/test/reference_client_test.dart`. The search screen is exercised only in the offline "no local match" test |
| 17.3 TTS, save, history actions | complete | `P/reference_client/test/client_actions_test.dart` taps the speaker (device voice), the save button ("My words") and a word in an example, then opens it from `HistoryScreen`, over sample packs and a real User_Database; recordings: `audio_client_test.dart`; Linux without a voice: `linux_tts_test.dart`. SDK level: `P/lexicon_sdk/test/offline_test.dart` |
| 17.4 offline operations | complete | `P/lexicon_sdk/test/offline_test.dart` (sockets and HTTP blocked), `P/reference_client/test/reference_client_test.dart` (offline tests) |
| 17.5 source and license shown | complete | `P/reference_client/test/reference_client_test.dart` ("shows source and license attribution for lexeme and sense") |
| 17.6, 17.7 offline limited to local content, no result when absent | complete | `P/reference_client/test/reference_client_test.dart` ("offline: lookup without a match shows no result in the sheet", "offline: search with no local match shows no result", "offline: unknown entry shows no result") |

### Requirement 18: Quality, testing, diagnostics

| Criteria | Status | Evidence |
|---|---|---|
| 18.1 unit tests for core, search, lookup, learning | complete | `P/lexicon_core/test/core_unit_test.dart`, `P/lexicon_search/test/search_unit_test.dart`, `P/lexicon_interactive_text/test/lookup_unit_test.dart`, `P/learning_engine/test/learning_unit_test.dart` |
| 18.2 repository integration on real SQLite | complete | `P/lexicon_data/test/repository_integration_test.dart`, `P/lexicon_data/test/knowledge_repositories_test.dart` |
| 18.3 import tests on fixture | complete | `P/import_pipeline/test/fixture_import_test.dart` |
| 18.4 search query kinds | complete | `P/lexicon_search/test/search_unit_test.dart`, `P/lexicon_search/test/search_engine_test.dart`, `P/lexicon_search/test/fuzzy_test.dart` |
| 18.5 lookup tests | complete | `P/lexicon_interactive_text/test/lookup_unit_test.dart`, `P/lexicon_interactive_text/test/lookup_session_test.dart`, property tests in the same directory |
| 18.6 offline tests | complete | `P/lexicon_sdk/test/offline_test.dart` |
| 18.7 migration tests | complete | `P/lexicon_data/test/user_database_schema_migration_test.dart` (snapshot `P/lexicon_data/drift_schemas/user/drift_schema_v1.json`). Only schema v1 exists, so the test upgrades from no prior released version beyond v1 |
| 18.8 release replacement keeps user data | complete | `P/lexicon_data/test/repository_integration_test.dart` ("replacing the release with a newer one keeps all user records"), `P/lexicon_data/test/property_release_swap_test.dart` |
| 18.9 benchmarks with device and size | complete | `P/lexicon_sdk/benchmark/results/search_lookup_100k.md`, `P/import_pipeline/benchmark/results/import_100k.md` (import p95 41.0 s, no target defined, 155.4 MiB output). Sources: `P/lexicon_sdk/benchmark/bin/search_lookup_benchmark.dart`, `P/import_pipeline/benchmark/bin/import_benchmark.dart` |
| 18.10 typed errors from public SDK operations | partial | `P/lexicon_sdk/test/lexicon_sdk_test.dart` (DatabaseOpenError, CapabilityUnavailableError), `P/lexicon_core/test/core_unit_test.dart` (Result, LkpError). Not every public operation has a failure-path test |
| 18.11 logging interface, no sensitive data | partial | `P/lexicon_core/test/value_types_test.dart` ("LkpLogger redaction"). No test checks that the other packages avoid logging notes, recordings or cloud text |
| 18.12 full suite passes in CI before a phase is complete | complete | [CI run #12](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48458516910) on `97f3824`, the commit that closes the MVP phase (checkpoint 20): `full-suite` and `phase-gate` succeeded. Making `phase-gate` a required check is tracked under 16.8 |

### Requirement 19: Documentation and phase gates

| Criteria | Status | Evidence |
|---|---|---|
| 19.1 documentation set | doc-only | `docs/` index in `docs/README.md`: vision, requirements, architecture, domain-model, data-architecture, database-schema, package-architecture, sdk-design, data-sources-and-licensing, data-import-pipeline, interactive-lookup, speech-engine, learning-engine, ai-engine, security-and-privacy, performance-strategy, roadmap, this file |
| 19.2 ADRs | doc-only | `docs/adr/0001-drift-sqlite.md` to `docs/adr/0006-package-layering.md` |
| 19.3, 19.4 planning documents and categories | doc-only | `docs/planning/foundation.md`, `docs/planning/mvp.md`, `docs/planning/post-mvp.md`, `docs/planning/future.md`, `docs/planning/README.md` |
| 19.5 SQLite and Drift evaluation | doc-only | `docs/adr/0001-drift-sqlite.md`, `docs/data-architecture.md` |
| 19.6, 19.7, 19.9 approval before implementation, halt at gate | doc-only | Approval was given by the user in-session at task 3 and is recorded as complete in `.kiro/specs/language-knowledge-platform/tasks.md`. No automated test applies and there is no separate written approval artifact. The ADRs were updated to `Accepted` on that basis |
| 19.8 status document cites evidence | complete | This document. Rows without cited tests use `partial` or `doc-only` |

### Requirement 20: Extensibility constraints

| Criteria | Status | Evidence |
|---|---|---|
| 20.1 new language via data | complete | `P/lexicon_sdk/test/extensibility_test.dart` ("search, lookup and save work for fr and de with no new code"), `P/import_pipeline/test/extensibility_adapter_test.dart` |
| 20.2, 20.3 per-language strategy and default fallback | complete | `P/lexicon_core/test/language_strategy_test.dart`, `P/lexicon_core/test/core_unit_test.dart`, `P/lexicon_sdk/test/extensibility_test.dart`, `P/lexicon_interactive_text/test/language_strategies_test.dart` |
| 20.4 new import adapter without stage changes | complete | `P/import_pipeline/test/extensibility_adapter_test.dart` |
| 20.5 new TTS, ASR, AI providers | complete | `P/lexicon_sdk/test/extensibility_test.dart` ("TTS, ASR and AI stubs register and leave search/lookup/learning alone") |
| 20.6, 20.7 `id`, `last_modified`, per-skill progress with optional CEFR | complete | `P/lexicon_data/test/reservation_schema_test.dart` |
| 20.8 no backend dependency | complete | `test/dependency_policy_test.dart` (root) fails if any package's `dependencies` include an HTTP, socket, gRPC, GraphQL, Firebase, Supabase or similar client; `P/lexicon_sdk/test/offline_test.dart` shows core operations run with sockets blocked |

## Post-MVP

### PM-6: FSRS scheduling (`.kiro/specs/pm-6-fsrs/`, ADR 0007)

Local run, 2026-12-10 (Windows 11, Flutter 3.47.2, Dart 3.13.2): layering check, `dart analyze --fatal-infos .`, and every package's tests passed (learning_engine 103, lexicon_sdk 20, reference_client 6, others unchanged). GitHub [CI run #13](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48499318161) on `1ec5ca8` (PM-6 code in `176b3c7`, changelog in `1ec5ca8`): `full-suite` and `phase-gate` succeeded.

| PM-6 criteria | Status | Evidence |
|---|---|---|
| 1.1-1.3 FSRS-6 behind `SrsAlgorithm`, reference formulas, default parameters | complete | `P/learning_engine/lib/src/srs/fsrs_algorithm.dart`; golden values from py-fsrs `tests/test_basic.py` in `P/learning_engine/test/fsrs_golden_test.dart` (interval sequence `[0, 2, 11, 46, 163, 498, 0, 0, 2, 4, 7, 12, 21]`, S 53.62691 and D 6.3574867, ten Easy reviews give D 1) |
| 1.4-1.6 parameter, retention, interval and step validation; steps and empty step lists | complete | `P/learning_engine/test/fsrs_unit_test.dart` (constructor validation, scheduling groups) |
| 1.7 bounds | complete | `P/learning_engine/test/property_fsrs_test.dart` (F5, random in-bounds parameter sets) |
| 1.8 non-FSRS state rejected | complete | `P/learning_engine/test/fsrs_unit_test.dart` ("a non-FSRS state is rejected") |
| 2.1-2.3 rating mapping | complete | `P/learning_engine/test/fsrs_unit_test.dart` (rating mapping group) |
| 3.1-3.3 purity, strictly after now, rating monotonicity | complete | `P/learning_engine/test/property_fsrs_test.dart` (F1, F2, F3; the shared checks in `P/learning_engine/test/support/srs_checks.dart` also run on SM-2) |
| 3.4 retention ordering | complete | `P/learning_engine/test/property_fsrs_test.dart` (F4) |
| 4.1-4.4 state in `algorithmData`, MVP JSON unchanged, no schema change | complete | `P/learning_engine/test/property_srs_state_json_test.dart` (F6, MVP JSON byte-identical); User_Database schema version unchanged |
| 5.1-5.3 dispatcher, SM-2 cards stay on SM-2, unknown discriminator | complete | `P/learning_engine/test/property_srs_dispatcher_test.dart` (F7), `P/learning_engine/test/fsrs_flashcards_test.dart` (mixed deck, unknown discriminator leaves the card unchanged) |
| 5.4 SDK choice, SM-2 default | complete | `P/lexicon_sdk/test/srs_choice_test.dart` |
| 5.5 `rescheduleFromHistory` | complete | `P/learning_engine/test/fsrs_flashcards_test.dart` (F8 against folding `schedule`; unknown card, empty history, bad history writes nothing) |
| 6.2 Properties 38, 39, 40 on FSRS | complete | 38 and 40: `P/learning_engine/test/property_fsrs_test.dart`; 39: an example-based test with FSRS cards in `P/learning_engine/test/fsrs_flashcards_test.dart` ("due filtering includes FSRS cards"). The due query reads only `next_review_time` and did not change, so the platform's Property 39 test covers it |
| 6.4 existing SM-2 tests unchanged | complete | No existing test file was edited; all pass |
| 6.5 status with CI evidence | complete | [CI run #13](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48499318161) |

### PM-1: Tatoeba example sentences (`.kiro/specs/pm-1-tatoeba/`, ADR 0008)

Code, tests and docs are done (tasks 1 to 9). Release 2026.12.10 was built (task 10, see `docs/releases/2026.12.10.build.json`) but, by the user's decision of 2026-12-10, is not published: it is kept as the internal source for language packs. Evidence: [CI run #16](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48515645047) on `fbfcd8c` (PM-1 code in `1d8efb0`). `full-suite` and `phase-gate` succeeded.

| PM-1 criteria | Status | Evidence |
|---|---|---|
| 1.1-1.7 Tatoeba adapter | complete | `P/import_pipeline/test/tatoeba_adapter_test.dart` (unit tests, malformed line, options; Property T7, line-order independence and only paired sentences) |
| 2.1-2.7 per-record license override | complete | `P/import_pipeline/test/license_override_test.dart` (Property T6, fingerprint checks); per-sentence CC BY / CC0 credits in `P/import_pipeline/test/tatoeba_import_test.dart` |
| 2.2 license gate still applies | complete | `P/import_pipeline/test/tatoeba_import_test.dart` ("a Tatoeba source without license documentation is rejected") |
| 3.1-3.8 linking, longest match, case, cap, drops, determinism | complete | `P/import_pipeline/test/property_example_linker_test.dart` (T1 order and batch independence, T2 cap and ranking, T3 longest match, T4 exact before folded, T5 integrity); exact expectations in `P/import_pipeline/test/tatoeba_import_test.dart` ("look up" as one expression, Vietnamese "xe đạp", ranks, dropped pair) |
| 4.1-4.3 sentence translations | complete | `P/import_pipeline/test/tatoeba_import_test.dart`, `P/lexicon_data/test/example_links_test.dart` |
| 5.1-5.6 format 2, `user_version` 1, format 1 compatibility, manifest, integrity | complete | `P/lexicon_data/test/example_links_test.dart` (format 1 and 2, `user_version`), `P/import_pipeline/test/tatoeba_import_test.dart` (manifest `formatVersion`, counts, a Kaikki-only build), `checkReleaseIntegrity` in both publishers |
| 6.1-6.5 repository, SDK, client | complete | `P/lexicon_data/test/example_links_test.dart`, `P/lexicon_sdk/test/examples_test.dart`, `P/reference_client/test/examples_section_test.dart` |
| 7.1-7.2 tests and docs | complete | The files above; ADR 0008, `docs/data-sources-and-licensing.md`, `docs/data-import-pipeline.md`, `docs/database-schema.md` |
| 7.3 release built | complete | Release 2026.12.10: 1,563,456 lexemes, 883,399 example sentences, 78,559 links, 23,730 sentence translations; build 33 min 42 s; SHA-256 `d9d952f2…3abf3da` |
| 7.4 release published | n/a | Not published, by the user's decision (internal source for language packs) |

### Language packs (`.kiro/specs/language-packs/`, ADR 0009)

Tasks 1 to 9 are done. Code in `2a15c3e`; [CI run #19](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48705257296) on `2a15c3e`: `full-suite` and `phase-gate` succeeded.

| Criteria | Status | Evidence |
|---|---|---|
| 1.1-1.2 `pack_info`, format 3, `user_version` 1 | complete | `P/lexicon_data/test/pack_info_test.dart` |
| 1.3-1.5 every lexeme in one pack of its language, owner rules, Hard_References | complete | `P/lexicon_data/test/property_pack_split_test.dart` (LP1, LP3), `P/import_pipeline/test/split_release_test.dart` |
| 1.6, 2.1-2.2 splitter, FTS per pack, manifest, `full` without tiers | complete | `P/import_pipeline/test/split_release_test.dart` |
| 2.3 lossless | complete | LP1; trial below |
| 2.4 deterministic | complete | LP2; the two trial runs gave identical SHA-256 |
| 2.5 no catalog on a violation | complete | `split_release_test.dart` ("a dangling Hard_Reference exits 65") |
| 2.6 bounded memory on 2026.12.10 | complete | Trial below (SQL `INSERT ... SELECT`, 256 MiB page caches) |
| 3.1-3.3 catalog, parse errors, plan | complete | `P/lexicon_data/test/pack_manager_test.dart` (PackCatalog group) |
| 4.1, 4.5, 6.2 `openPacks`, `openFiles`, installed languages | complete | `P/lexicon_sdk/test/open_packs_test.dart`; existing SDK tests unchanged |
| 4.2, 4.4 reads over full and partial Pack_Sets | complete | `P/lexicon_data/test/property_pack_set_test.dart` (LP4, LP5), `P/reference_client/test/pack_set_entry_test.dart` |
| 4.3 search | complete | `P/lexicon_search/test/property_multi_pack_search_test.dart` (LP6) |
| 4.6 open errors | complete | `pack_manager_test.dart` (KnowledgePackSet.open group) |
| 5.1-5.5 install, update, remove, orphans | complete | `pack_manager_test.dart` (PackManager group), `P/lexicon_data/test/property_pack_orphans_test.dart` (LP7) |
| 6.1 legacy files | complete | `pack_info_test.dart`, `open_packs_test.dart` |
| 7.1-7.4 tests, trial, docs | complete | The files above; ADR 0009, `docs/data-architecture.md`, `docs/database-schema.md`, `docs/sdk-design.md` |

Trial on release 2026.12.10 (Windows, 2026-12-11, `C:\Users\Dienv\lkp-data\split-2026.12.10.ps1`):

| | Full release | `en-full` | `vi-full` |
|---|---|---|---|
| File size | 3,969,581,056 | 3,564,556,288 | 343,150,592 |
| gzip | | 1,259,877,494 | 112,136,774 |
| Lexemes | 1,563,456 | 1,502,913 | 60,543 |
| Senses | 2,083,110 | 1,984,397 | 98,713 |
| Example sentences | 883,399 | 812,785 | 70,614 |
| Example links | 78,559 | 47,587 | 30,972 |
| Sentence translations | 23,730 | 11,865 | 11,865 |
| Source records | 5,293,656 | 4,604,373 | 509,593 |
| Split time | | 562 s | 92 s |

- Total split 11 min 17 s. Two runs gave the same SHA-256 (`0047bc7e…` and `cc0fe021…`).
- `import_pipeline/tool/split_check.dart`: every table has 0 missing and 0 extra rows. 179,690 source records of the full release are referenced by no row (41,576 `kaikki-enwiktionary`, 138,114 `kaikki-viwiktionary`) and are, by design, in no pack. Check time 908 s.
- `lexicon_sdk/tool/pack_spot_check.dart`: search, entries, senses, translations, examples and sentence translations for 8 English and Vietnamese words are the same on the full file and on the two packs. Opening took 3.5 s (full) and 3.2 s (packs). Vietnamese lookups were up to 2.5 times slower over the packs (602 to 887 ms against 241 to 392 ms); to look at in the size-reduction step.

### Vocabulary selection (`.kiro/specs/vocabulary-selection/`, ADR 0010)

Tasks 1 to 8 are done. Code in `de8184e`, `de88293` and the commit that records this trial. [CI run #23](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48757687163) on `de88293`: `full-suite` and `phase-gate` succeeded.

| Criteria | Status | Evidence |
|---|---|---|
| 1.1-1.3 inputs, licenses, NC/ND rejected, sources in manifests | complete | `P/import_pipeline/test/selection_test.dart`; `docs/data-sources-and-licensing.md` |
| 2.1-2.7 scores, curated lists, tiers, determinism | complete | `selection_test.dart`, `P/import_pipeline/test/property_selection_test.dart` (VS1, VS2) |
| 3.1-3.5 tier `none`, split against a selection | complete | `P/lexicon_data/test/property_pack_split_test.dart` (VS3), `selection_test.dart`; trial below |
| 4.1-4.6 forms and form-of links | complete | `P/import_pipeline/test/forms_test.dart`, `property_forms_test.dart` (VS4) |
| 5.1 unreferenced source records not written | complete | `deleteUnreferencedSourceRecords`; trial: 179,690 dropped at build, 0 left in 2026.12.12 |
| 5.2 size report | complete | `P/import_pipeline/tool/size_report.dart`; trial below |
| 5.3-5.4 attribution once per source (format 4), provenance complete | complete | `P/lexicon_data/test/pack_attribution_test.dart`, LP1 and LP4 with shared texts; trial below |
| 6.1 search skips other languages | complete | `P/lexicon_search/test/property_multi_pack_search_test.dart` (VS5) |
| 6.2 Vietnamese lookups over packs | complete | Trial below: 1.8 to 3.4 times faster than the full file |
| 7.1-7.4 report, trial, docs | complete | ADR 0010, `docs/data-import-pipeline.md`, `docs/data-architecture.md`, CHANGELOG |

Trial on release 2026.12.12 (Windows, 2026-12-12, `C:\Users\Dienv\lkp-data\trial-2026.12.12.ps1 -SkipBuild`, config [releases/2026.12.12.selection.json](releases/2026.12.12.selection.json)):

- **Build** (earlier the same day): 48 min 36 s; 1,563,456 lexemes, 887,560 lexeme forms, 5,113,551 source records (179,690 unreferenced ones no longer written); SHA-256 `a8cbc257…6b7`.
- **Selection** (4 min 35 s). Coverage is measured on odd-id Tatoeba sentences (D8):

  | | Words | Core words / lexemes | Ext words / lexemes | Coverage core | Coverage core + ext |
  |---|---|---|---|---|---|
  | en | 1,414,217 | 20,000 / 33,404 | 80,000 / 98,924 | 90.39% | 95.98% |
  | vi | 52,557 | 20,000 / 24,768 | 31,149 / 34,305 | 93.80% | 97.11% |

  The last core Words in English are "cosy", "blacksmith", "recollection", "tranquil" (Score 3.38). The first run, before tuning, ended in Tatoeba phrases and place names (Brunswick, Omaha) with core Coverage 91.99%, partly from names such as "Tom". The Vietnamese core tail is a tie at 4.45 from the syllable signal (see ADR 0010).
- **Packs** (split 3 min 45 s, format 4):

  | | en-core | en-ext | vi-core | vi-ext |
  |---|---|---|---|---|
  | File size | 290,439,168 | 370,339,840 | 129,773,568 | 134,127,616 |
  | gzip | 126,835,307 | 166,069,622 | 54,828,444 | 57,037,909 |
  | Lexemes | 33,404 | 98,924 | 24,768 | 34,305 |
  | Senses | 158,878 | 220,914 | 48,069 | 49,059 |
  | Example sentences | 173,232 | 150,630 | 47,910 | 23,739 |
  | Source records | 464,448 | 547,204 | 245,648 | 259,981 |
  | `source_record` share | 22.1% | 20.2% | 26.5% | 26.6% |

  In the first run (format 3, before tuning) en-core was 326 MiB with 37.4% in `source_record`, and vi-core 159 MiB with 43.0%. Format 4 makes the files 15 to 23% smaller; gzip sizes stay about the same, because gzip already compressed the repeated text.
- **Lossless.** `split_check --selection`: every table 0 missing and 0 extra (8 min 13 s).
- **Deterministic.** Two runs gave the same SHA-256 for all four packs (en-core `a5059c4a…`).
- **Spot check** (`lexicon_sdk/tool/pack_spot_check.dart`, 8 words). Opening took 3.9 s (full file) and 0.8 s (4 packs). Entries, senses, translations, examples and sentence translations are the same over the packs for every word. Exact hits are the same, except one folded match for "set" whose lexeme is not selected. Prefix hits differ by design, since unselected Words are in no pack.

  | Word | Full | Packs |
  |---|---|---|
  | house | 822 ms | 363 ms |
  | run | 624 ms | 331 ms |
  | look up | 68 ms | 136 ms |
  | set | 530 ms | 272 ms |
  | nhà | 606 ms | 288 ms |
  | xe đạp | 124 ms | 36 ms |
  | người | 485 ms | 266 ms |
  | chạy | 270 ms | 107 ms |

  "look up" was 42 to 61 ms over the packs in the two earlier runs, so the 136 ms is noise of a single measurement.

### Private user dictionary (`.kiro/specs/user-dictionary/`, ADR 0011)

Tasks 1 to 10 are done. Code in `97570fa`; [CI run #26](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48920160809) on `97570fa`: `full-suite` and `phase-gate` succeeded. Verified locally on 2026-12-12 (`C:\Users\Dienv\lkp-data\verify-step3.ps1`: analyze clean in six packages; `lexicon_core` 53, `lexicon_data` 81, `lexicon_search` 65, `learning_engine` 103, `lexicon_sdk` 32 tests, Reference_Client widget tests).

| Criteria | Status | Evidence |
|---|---|---|
| 1.1-1.6 create, edit, delete, validation, cascade | complete | `P/lexicon_data/test/user_dictionary_test.dart`, `property_user_dictionary_test.dart` (UD2) |
| 2.1-2.2 ids and provenance | complete | `P/lexicon_core/test/user_content_test.dart`, `user_dictionary_test.dart` |
| 2.3 marked in the Reference_Client | complete | `P/reference_client/test/user_dictionary_client_test.dart` |
| 3.1-3.4 layered reads, missing host | complete | `P/lexicon_data/test/property_layered_repositories_test.dart` (UD1), `user_dictionary_test.dart` |
| 4.1-4.3, 4.6 search and autocomplete | complete | `P/lexicon_search/test/user_dictionary_search_test.dart` (UD3) |
| 4.4-4.5 lookup, multiword entries at once | complete | `P/lexicon_sdk/test/user_dictionary_sdk_test.dart` |
| 5.1-5.3 learning, orphaning | complete | `user_dictionary_sdk_test.dart`, `property_user_dictionary_test.dart` (UD4) |
| 6.1-6.4 storage, migration, backup, no network | complete | `P/lexicon_data/test/property_user_schema_v2_migration_test.dart` (UD5), `user_database_schema_migration_test.dart`, `P/learning_engine/test/property_backup_round_trip_test.dart`; the store and search make no network calls |
| 7.2 latency with 10,000 User_Entries | complete | [benchmark result](../packages/lexicon_sdk/benchmark/results/user_dictionary_10k.md): search p95 44.7 ms, autocomplete 20.4 ms, lookup 0.9 ms (targets 100, 100, 50 ms) |
| 7.3 docs | complete | ADR 0011, `docs/sdk-design.md`, `docs/database-schema.md`, `docs/data-architecture.md`, `docs/security-and-privacy.md`, CHANGELOG |

### German (`.kiro/specs/german-language/`, ADR 0012)

Tasks 1 to 7 are done. Code in `691e37e` and `4ab2a04` ([CI run #29](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/48925947101) and [#30](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/49192414498): `full-suite` and `phase-gate` succeeded), plus the commit that records this trial.

| Criteria | Status | Evidence |
|---|---|---|
| 1.1-1.4 two Wiktionaries, sense links, split lists, form-of | complete | `P/import_pipeline/test/german_wiktionary_test.dart`; merge by `mergeLexemes` (`lexeme_merge_test.dart`) |
| 1.5 Tatoeba German | complete | Build config `docs/releases/2026.12.14.build.json`; trial below (de-core 229,289 example sentences, 137,133 sentence translations) |
| 2.1-2.3 selection inputs, Deutsch im Blick deck | complete | `P/import_pipeline/test/selection_test.dart` ("a deck with several headwords per cell is cleaned"); licenses in `docs/data-sources-and-licensing.md` |
| 3.1 German tokenizer | complete | `P/lexicon_sdk/test/german_test.dart` |
| 3.2, 3.5 compound parts, deterministic, a Word is never split | complete | `P/lexicon_interactive_text/test/property_german_test.dart` (DE1), `P/lexicon_interactive_text/test/german_test.dart`, `P/lexicon_sdk/test/german_test.dart` |
| 3.3 separable verb before the stem | complete | `property_german_test.dart` (DE2), `german_test.dart` in both packages |
| 3.4 search ranking unchanged | complete | No change to `lexicon_search`; its tests pass unchanged |
| 4.1-4.4 translations by language, indirect through English, at read time | complete | `P/lexicon_data/test/pivot_translations_test.dart` (DE3), `P/lexicon_sdk/test/german_test.dart` |
| 4.5 Reference_Client groups and marks | complete | `P/reference_client/test/german_client_test.dart` |
| 5.1-5.2, 6.2 packs, sizes, latency, en/vi comparison | complete | Second trial below; 5.2 as revised with the user (2026-12-14) |
| 6.1, 6.3 property tests, additive API, docs | complete | DE1 200 runs, DE2 200, DE3 150; ADR 0012, `docs/data-import-pipeline.md`, `docs/data-sources-and-licensing.md`, `docs/data-architecture.md`, `docs/sdk-design.md`, `docs/interactive-lookup.md`, CHANGELOG |

Trials of release 2026.12.14 (Windows, `C:\Users\Dienv\lkp-data\trial-2026.12.14.ps1`). The first (2026-12-12) found changed translation ids and lost sentence translations in the English and Vietnamese packs, the astrology sense of "Haus" first and a wrong indirect translation for the place name "Haus"; the fixes are in ADR 0012. The second (2026-12-14):

- **Build** 4 h 19 min (first trial 5 h 37 min): 2,655,557 lexemes, 5,953,372 senses, 1,726,883 example sentences, 438,018 sentence translations; SHA-256 `75d2352f…fe1f`. Longest publish steps: VACUUM 28 min, linking 990,185 corpus sentences 27 min (with `LemmaKeyFilter`), unreferenced source records 27 min.
- **Selection**: de 1,068,017 Words, core 20,000 / 23,412 lexemes, ext 80,000 / 85,478; Coverage 94.12% (core), 97.18% (core + ext). en and vi as in 2026.12.12.
- **Packs** (split 28 min, `split_check` LOSSLESS):

  | | de-core | de-ext | en-core | en-ext | vi-core | vi-ext |
  |---|---|---|---|---|---|---|
  | File size | 306,487,296 | 481,067,008 | 403,709,952 | 439,259,136 | 132,243,456 | 134,152,192 |
  | gzip | 131,770,505 | 215,764,340 | 173,687,164 | 196,704,490 | 55,840,198 | 57,056,071 |
  | Lexemes | 23,412 | 85,478 | 33,404 | 98,924 | 24,768 | 34,305 |
  | Example sentences | 229,289 | 242,261 | 280,368 | 198,886 | 51,030 | 23,757 |
  | Sentence translations | 137,133 | 50,151 | 148,974 | 61,635 | 16,278 | 2,514 |

  en-core grew from 290 MB (2026.12.12) with about 110,000 English sentences paired with German or kept as translations; the user accepted the size.
- **en/vi against 2026.12.12** (`tool/compare_packs.dart`): lexemes, forms, senses, translations and pronunciations lose no row; the English packs gain 55,900 and 54,308 translations into German. Example sentences were chosen again: en-core 2,726 removed and 109,862 added, vi-core 229 and 3,349; vi-core has 16,278 sentence translations (2026.12.12: about 10,700). The "removed" source records differ only in `dataset_version` (`tatoeba-2026-12-05` → `tatoeba-2026-12-12`; `tool/diff_rows.dart`).
- **German spot check** (`lexicon_sdk/tool/german_spot_check.dart`): "Straßenbahnhaltestelle" → Straßenbahn + Haltestelle; "rufe" and "an" in "Ich rufe dich morgen an" → anrufen first; "fängt … an" → anfangen; "an" in "Ich denke an dich" stays a preposition; "Haus" in "Das Haus ist alt." → "house, building" first, the place name "Haus" gets no indirect translation; indirect Vietnamese for Arbeitszimmer (văn phòng), Straßenbahn (tàu điện), Haltestelle (trạm xe buýt). Lookup p95 33.2 ms over 160 lookups (budget 50 ms); translations by language p95 49.0 ms.

### Chinese (`.kiro/specs/chinese-language/`, ADR 0013)

Tasks 1 to 8 are done. Code in `0d16e19` ([CI run #33](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/49445056595) succeeded) and `1b41a88` (fixes after the first trial, [CI run #34](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/49705108277) succeeded), plus the commit that records this trial.

| Criteria | Status | Evidence |
|---|---|---|
| 1.1-1.7 three sources, Simplified lemma, Traditional and pinyin forms, merge key, Tatoeba `cmn` | complete | `P/import_pipeline/test/cedict_adapter_test.dart` (ZH3), `chinese_wiktionary_test.dart`, `chinese_merge_test.dart`, `P/lexicon_core/test/pinyin_test.dart` (ZH2); build config `docs/releases/2026.12.16.build.json` |
| 2.1-2.3 selection with wordfreq `large_zh`, corpus counts and Coverage through Segmentation | complete | `P/import_pipeline/test/selection_test.dart` ("Chinese: the matcher counts segmented Words"); trial below |
| 3.1-3.5 segmentation, lookup by either spelling, character parts | complete | `P/lexicon_core/test/chinese_segmenter_test.dart` (ZH1), `P/import_pipeline/test/chinese_linking_test.dart`, `P/lexicon_sdk/test/chinese_test.dart`, `property_chinese_script_test.dart` (ZH4) |
| 4.1-4.3 search by Traditional spelling, Reference_Client | complete | `chinese_test.dart`, ZH4, `P/reference_client/test/chinese_client_test.dart` |
| 5.1-5.3 pack format 5, eight packs, en/vi/de unchanged | complete | `P/lexicon_data/test/property_word_frequency_test.dart` (ZH5); trial below |
| 6.1-6.3 property tests, additive API, docs | complete | ZH1 to ZH5 with at least 100 runs each; ADR 0013, `docs/data-import-pipeline.md`, `docs/data-sources-and-licensing.md`, `docs/data-architecture.md`, `docs/sdk-design.md`, `docs/interactive-lookup.md`, CHANGELOG |

Trials of release 2026.12.16 (Windows, `C:\Users\Dienv\lkp-data\trial-2026.12.16.ps1`). The first (2026-12-15) took 16 h 2 min and found Mandarin translations of the English Wiktionary mostly unread (`cmn`, "詞典 /词典"), 505 zhwiktionary redirect stubs as senses, 中国 starting with the Chūgoku region, and no indirect translations for Words without a part of speech or for 中国 (noun) through "China" (name); the fixes are in ADR 0013. The second (2026-12-16):

- **Build** 4 h 56 min (first trial 16 h 2 min): 3,067,430 lexemes, 6,521,405 senses, 1,941,115 example sentences, 601,042 sentence translations; SHA-256 `74b4937d…8421`. Longest publish steps: VACUUM 32 min, linking 1,100,134 corpus sentences 28 min, unreferenced source records 25 min, source records 19 min, senses and translations 18 min.
- **Selection** (29 min): zh 404,993 Words, core 20,000 / 21,449 lexemes, ext 80,000 / 82,846; Coverage 94.40% (core), 97.93% (core + ext). en, vi and de as in 2026.12.14. `word_frequencies.tsv` 313,967 rows.
- **Packs** (split 38 min, `split_check` LOSSLESS):

  | | zh-core | zh-ext | en-core | en-ext |
  |---|---|---|---|---|
  | File size | 175,480,832 | 273,317,888 | 432,644,096 | 458,821,632 |
  | gzip | 77,299,103 | 126,852,112 | 185,533,328 | 205,227,083 |
  | Lexemes | 21,449 | 82,846 | 33,404 | 98,924 |
  | Example sentences | 111,328 | 44,882 | 293,980 | 201,881 |
  | Sentence translations | 73,290 | 16,127 | 188,959 | 71,034 |
  | `word_frequency` rows | 30,642 | 127,104 | - | - |

  de-core, de-ext, vi-core and vi-ext are 309,919,744, 482,025,472, 131,702,784 and 134,213,632 bytes.
- **en/vi/de against 2026.12.14** (`tool/compare_packs.dart`): lexemes, forms, senses, translations and pronunciations lose no row; en-core gains 30,893 translations into Chinese. Example sentences were chosen again (5.2 as revised): en-core 17,967 removed and 31,579 added, de-core 19,771 and 21,455, vi-core 1,433 and 593 (sentence translations 16,278 → 15,666).
- **Chinese spot check** (`lexicon_sdk/tool/chinese_spot_check.dart`): 研究生命起源 → 研究 | 生命 | 起源; 他是研究生 → 他 | 是 | 研究生; 我們在北京大學學習 → 我們 | 在 | 北京大學 | 學習. 中国 and 中國 → 中国 "China (a country in Asia; capital: Beijing)" first, pinyin Zhōngguó, Traditional 中國, Vietnamese Trung Quốc and Trung Hoa through English "China"; 學習 → 学习 (học, học tập), then 學 and 習 as character parts; 银行 → ngân hàng. Search 學習 and 中國 find 学习 and 中国 first. Tokenize p95 0.1 ms over 250 texts; lookup p95 25.6 ms over 160 lookups (budget 50 ms).
- **German spot check** unchanged. `pack_spot_check` reports differences only in search hits of Words outside the selection, as in 2026.12.14; entries, senses, translations and examples are the same.

### PM-2: Pronunciation audio (`.kiro/specs/pm-2-audio/`, ADR 0014)

Tasks 1 to 7 are done. Code in `47605d6`, `2fe247b` and `3a25436` (MP3 URL fix, [CI run #40](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/50430337488) succeeded), plus the commit that records this trial.

| Criteria | Status | Evidence |
|---|---|---|
| 1.1 Commons file name and region per Lexeme in the release metadata | complete | `P/import_pipeline/test/audio_import_test.dart` |
| 1.2 license gate, skipped licenses counted | complete | `P/import_pipeline/test/commons_metadata_test.dart` (AU1); trial below |
| 1.3 shared files, 3 per region, 10 s limit | complete | `P/import_pipeline/test/audio_build_test.dart` |
| 1.4 license, Credit and Commons page on every Clip | complete | `P/lexicon_data/test/property_audio_pack_test.dart` (AU2), `P/lexicon_sdk/test/audio_test.dart` |
| 1.5 User-Agent, one request at a time, caches, resume | complete | `commons_metadata_test.dart` ("batches of 50, cached"), `audio_build_test.dart` ("caching every request", "a missing marker is retried when the URL changes"); the rebuild below reused every cached answer |
| 2.1 one Audio_Pack per language, MP3 | complete | `audio_build_test.dart`; trial below |
| 2.2 depends on core; installed and removed by `PackManager` | complete | `P/lexicon_data/test/pack_manager_audio_media_test.dart`: refused without en-core, installed with its checksum, opened through the Pack_Set, updated to a newer version, keeps en-core from removal, removed; a damaged file keeps the installed one; saved vocabulary untouched. Also `audio_test.dart`, AU2 |
| 2.3 dictionary packs keep every row | complete | `compare_packs` (AU4) below |
| 2.4 Pack_Set without Audio_Pack as before | complete | `audio_test.dart` ("without an audio pack") |
| 3.1-3.3 clips, TTS chain order, no audio dependency in the SDK | complete | `audio_test.dart` (AU3), `test/dependency_policy_test.dart` |
| 3.4 Reference_Client plays and credits | complete | `P/reference_client/test/audio_client_test.dart` |
| 4.1-4.3 property tests, trial, docs | complete | AU1 to AU4 with at least 100 runs each; ADR 0014, `docs/data-sources-and-licensing.md`, `docs/sdk-design.md`, CHANGELOG |

Trial of release 2026.12.18 (Windows, `C:\Users\Dienv\lkp-data\trial-2026.12.18.ps1`):

- **Build** 4 h 55 min, **selection** 22 min, **split** 33 min; selection the same as 2026.12.16. `split_check` LOSSLESS.
- **AU4** (`compare_packs` against 2026.12.16, all eight dictionary packs): no row removed or added in any table. `pack_spot_check`: ALL SAME.
- **First audio build** (2026-12-18, 31 h 44 min, mostly downloads): 15,356 English and 1,389 Chinese recordings could not be downloaded because the URL used the file name as written (`en-us-kneel.ogg`) instead of the stored title (`En-us-kneel.ogg`). Fixed in `3a25436`.
- **Audio rebuild** (2026-12-19, `-AudioOnly`, 4 h 53 min; Commons answers, downloads and encodings from the cache):

  | | en | vi | de | zh |
  |---|---|---|---|---|
  | Clips | 39,752 | 2,658 | 29,728 | 4,310 |
  | Core lexemes with a clip | 26,289 / 33,404 (78.7%) | 2,392 / 24,768 (9.7%) | 22,269 / 23,412 (95.1%) | 4,243 / 21,449 (19.8%) |
  | Clip bytes | 173.3 MB | 9.9 MB | 202.6 MB | 21.6 MB |
  | Not downloadable | 18 | 0 | 144 | 12 |
  | Missing on Commons | 11 | 0 | 28 | 1 |
  | Longer than 10 s | 11 | 0 | 1 | 0 |
  | Skipped licenses | FAL 9, GFDL 3 | - | GFDL 22 | - |
  | Pack file | 228,556,800 | 14,450,688 | 251,252,736 | 27,082,752 |
  | gzip | 155,525,643 | 10,337,718 | 206,638,278 | 22,263,857 |

  Encoding failures: 0. MP3s are mono, 22.05 kHz, 32 kbit/s; the user approved the quality by listening to samples after the first build.
- **Audio spot check** (`lexicon_sdk/tool/audio_spot_check.dart`, 17 lookups): house, water, beautiful, nhà, nước, Haus, Straßenbahn, anrufen, 学习, 中国 and 你好 have clips with license and credit; `getAudioClips` p50 5.3 ms, p95 13.6 ms.

### Release readiness (`.kiro/specs/release-readiness/`, ADR 0016)

Tasks 1 to 8 are done; SDK 0.9.0. Commits from `b1f0c84` (task 1) to the 0.9.0 commit; CI runs #45 to #54 succeeded, with the five platform builds from #48.

| Criteria | Status | Evidence |
|---|---|---|
| 1.1 share-alike ADR | doc-only | `docs/adr/0016-share-alike-distribution.md` |
| 1.2 every pack lists its Data_Sources | complete | `P/lexicon_data/test/pack_source_test.dart` (RR1); the 16 packs of 2026.12.18 have `pack_source` (`docs/releases/2026.12.18-bundle.md`) |
| 1.3 merged Data_Sources from the SDK | complete | `pack_source_test.dart` (RR1, merge without duplicates) |
| 1.4 license texts and URLs | complete | `P/lexicon_sdk/lib/licenses.dart`; `P/reference_client/test/credits_screen_test.dart` |
| 1.5 credits screen from the SDK only | complete | `credits_screen_test.dart` |
| 1.6 licenses checked on the official sites | doc-only | `docs/data-sources-and-licensing.md`, checked 2026-12-21, confirmed by the user |
| 2.1 builds and starts on the five platforms | partial | Builds: CI job `build` (linux, apk, windows, macos, ios) since [run #48](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/50742180114). Started on a device: Android only (Galaxy Note10+); Windows was built locally in task 1. iOS, macOS, Windows and Linux still need the device checklist |
| 2.2 CI builds every platform | complete | `.github/workflows/ci.yml` job `build`; `phase-gate` needs it |
| 2.3 no device voice: recordings play, other words say so | complete | `P/reference_client/test/linux_tts_sdk_test.dart`, `linux_tts_test.dart` |
| 2.4 device checklist with results per device | partial | `docs/device-checklist.md`; results for Android only (steps 1 to 4, 6, 9) |
| 3.1 Bundled_Packs opened in place, checked once per version | complete | `P/lexicon_data/test/bundled_packs_test.dart` (RR2), `P/lexicon_sdk/test/bundled_packs_test.dart`; desktop 28 s / 1.2 s, phone 45 s / 1.1 s |
| 3.2 how to ship per platform | doc-only | `docs/shipping-packs.md`, `docs/releases/2026.12.18-bundle.md` |
| 4.1 privacy document | doc-only | `docs/privacy.md` (checked against the code, the release APK permissions and the macOS entitlements) |
| 5.1 `PackManager` with audio and media packs | complete | `P/lexicon_data/test/pack_manager_audio_media_test.dart` |
| 5.2 widget tests for TTS, save, history | complete | `P/reference_client/test/client_actions_test.dart` |
| 5.3 benchmark on a real device | complete | `BenchmarkScreen` (`BENCH=true`), `P/reference_client/test/device_benchmark_test.dart`; `P/reference_client/benchmark/results/device_sm-n975f_2026.12.18.md` |
| 5.4 version, CHANGELOG, open gaps | complete | `P/lexicon_sdk/pubspec.yaml` 0.9.0, `P/lexicon_sdk/CHANGELOG.md` section 0.9.0, git tag `sdk-v0.9.0`; open gaps below |

Found and fixed on the way: missing `uses-material-design` (icons drew as CJK glyphs in release builds), doubled IPA slashes, and the slow search with several packs (task 6.4, 6.5).

### Media: illustrations (`.kiro/specs/media/`, ADR 0015)

Tasks 1 to 7 are done. Code in `594b339` ([CI run #43](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/50465472690) succeeded).

| Criteria | Status | Evidence |
|---|---|---|
| 1.1 commercial licenses only; license, credit, source per Illustration | complete | `P/lexicon_data/test/property_media_pack_test.dart` (ME2); trial: licenses Apache-2.0 and PD only |
| 1.2 pinned CLDR and Noto, recorded in the report | complete | `P/import_pipeline/test/media_build_test.dart` ("builds a media pack…", `media_report.json` inputs) |
| 1.3 licenses listed in docs and on a licenses screen | complete | `docs/data-sources-and-licensing.md`; `P/reference_client/test/media_client_test.dart` ("the licenses page lists…") |
| 2.1-2.3 matching rule M4, exclusions, at most 3 per Lexeme | complete | `media_build_test.dart` (ME1 and unit tests) |
| 2.4 counts and a 100-match review sample in the report | complete | `media_report.json` of the trial |
| 3.1 one Media_Pack per language | complete | trial below |
| 3.2 depends on core; opened like any pack | complete | `P/lexicon_data/test/pack_manager_audio_media_test.dart` (install, open, removal order, wrong file rejected, as for audio) and `property_media_pack_test.dart` (refused without its core pack) |
| 3.3 dictionary and audio packs unchanged | complete | trial: SHA-256 of the 12 packs before and after |
| 3.4 Pack_Set without a Media_Pack as before | complete | `P/lexicon_sdk/test/media_test.dart` (ME3) |
| 4.1-4.2 SDK returns bytes, type and credit; no image dependency | complete | `media_test.dart`; `test/dependency_policy_test.dart` |
| 4.3 Reference_Client draws the first picture and its credit | complete | `media_client_test.dart` |
| 5.1-5.3 property tests, trial, docs | complete | ME1 to ME3 with 100 runs each, ME4 in the trial; ADR 0015, `docs/sdk-design.md`, CHANGELOG |

Sample check (task 1, 2026-12-19): the first rule (any rare keyword) was about half wrong; the user approved the revised M4. Trial of release 2026.12.18 (`C:\Users\Dienv\lkp-data\media-trial.ps1`, inputs CLDR 49.0.0, emoji-test 18.0, Noto `v2026-09-24-unicode18_0`):

| | en | vi | de | zh |
|---|---|---|---|---|
| Core lexemes with a picture | 435 of 33,404 | 336 of 24,768 | 572 of 23,412 | 391 of 21,449 |
| First picture by rule (name / head / flag) | 431 / - / 4 | 323 / - / 13 | 464 / 87 / 21 | 385 / - / 6 |
| Pictures / artworks | 435 / 435 | 336 / 336 | 599 / 579 | 391 / 391 |
| Pack file | 5,832,704 | 4,878,336 | 7,598,080 | 5,255,168 |
| gzip | 2,649,407 | 2,264,654 | 3,572,855 | 2,343,981 |

- Build 26 s; no missing artwork, no broken SVG; skipped per language: 2,045 skin-tone variants, 389 non-emoji characters, 16 hair, 12 keycaps.
- ME4: the 8 dictionary packs and 4 audio packs have the same SHA-256 before and after.
- Spot check (`lexicon_sdk/tool/media_spot_check.dart`): dog, house, chó, máy ảnh, Việt Nam (flag), Hund, Ballon, Deutschland (flag), 菠萝, 手机 have pictures; apple, Germany and 狗 have none (no noun lemma equal to the emoji name in core, or the country is not a core proper name). `getIllustrations` p50 1.6 ms, p95 8.1 ms over 18 reads.

## Open gaps

Updated 2026-12-21 (release-readiness task 8, SDK 0.9.0).

1. `phase-gate` is a required check on `main`, but the owner bypasses it for direct pushes (16.8); changes from others should come as pull requests.
2. Dataset_Release 2026.12.18 is published (2026-12-30) as GitHub releases [`data-2026.12.18`](https://github.com/Dienvu1008/Language-Knowledge-Platform/releases/tag/data-2026.12.18) (the 16 packs, checked against `catalog.json` before and after upload) and [`data-2026.12.18-full`](https://github.com/Dienvu1008/Language-Knowledge-Platform/releases/tag/data-2026.12.18-full) (the full release in 3 parts under GitHub's 2 GiB limit; joining and decompressing them gives the manifest checksum). `example/download_release.dart` downloads all three layouts (packs by language or id, one `.gz`, `.gz` parts), tested against a local server in `P/lexicon_sdk/test/release_download_test.dart` and against GitHub (`--packs vi-media`).
3. Devices: only Android has been checked on a real device. iOS, macOS, Windows and Linux are built in CI but not yet run through `docs/device-checklist.md` (release-readiness 2.1, 2.4). On Android the device voice, save, history, credits and the vi, de and zh entries still need a manual check.
4. No grammar package (15.3) and no automated test with a real OS voice (9.1).
5. Benchmarks cover one desktop and one phone (Galaxy Note10+) (5.12, 6.12, 18.9).
6. German lookup misses the 50 ms p95 target on the phone by 2 ms (51.9 ms, 6.12): the separable particle "mit" takes 57 ms because each word of the clause is looked up as a verb candidate, one query per candidate and pack. Accepted by the user on 2026-12-21; if needed, one `IN (...)` query per pack would batch them (release-readiness task 6.5).

## Notes

- A row without evidence must not use the status `complete`.
- Requirement 6.13 is a scoping rule and is marked `n/a`.
