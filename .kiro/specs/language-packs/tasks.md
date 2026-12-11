# Implementation Plan: Language packs

Packages: `lexicon_data`, `lexicon_search`, `import_pipeline`, `lexicon_sdk`, `reference_client`.
Property tests use `package:glados` with at least 100 runs and carry
`// Feature: language-packs, Property LP<n>: <title>`.

Implementation notes (see ADR 0009):
- The splitter library is `package:lexicon_data/pack_tools.dart`, so the tests of the runtime
  packages can build packs; `import_pipeline` has the CLI. LP1 to LP3 therefore live in
  `lexicon_data/test`.
- Property fixtures are random releases written with SQL (`package:lexicon_data/pack_testing.dart`)
  rather than built through the stub-adapter pipeline.

## Tasks

- [x] 1. Pack format
  - [x] 1.1 Add `pack_info` to the Knowledge_Database schema (format 3, `user_version` stays 1); `PackInfo` type with read and legacy fallback
    - _Requirements: 1.1, 1.2, 6.1_
  - [x] 1.2 Unit tests: `pack_info` round trip, legacy file gives a `legacy` pack
    - _Requirements: 1.1, 6.1_

- [x] 2. Splitter
  - [x] 2.1 Implement `split_release` (tier assignment, per-pack copy rules incl. corpus sentence copies, source records, FTS, `VACUUM`, SHA-256, manifest) and the catalog writer
    - _Requirements: 1.3, 1.4, 1.6, 2.1, 2.2, 2.4, 2.6, 3.1_
  - [x] 2.2 Implement the Hard_Reference check (exit 65, no catalog)
    - _Requirements: 1.5, 2.5_
  - [x] 2.3 Unit tests on a fixture: `full`, `core`/`ext`, empty tier, corpus sentence in two tiers, Soft_Reference translation
    - _Requirements: 1.4, 1.5, 2.2_
  - [x] 2.4 Property tests LP1, LP2, LP3
    - _Requirements: 1.3, 1.4, 1.5, 2.3, 2.4, 2.5_

- [x] 3. Pack set and composite reads
  - [x] 3.1 `KnowledgePackSet.open` with validation errors; composite repositories per the design table
    - _Requirements: 4.1, 4.2, 4.4, 4.6, 6.1_
  - [x] 3.2 `MultiPackSearchEngine` (search and autocomplete merge)
    - _Requirements: 4.3_
  - [x] 3.3 Property tests LP4, LP5, LP6
    - _Requirements: 4.2, 4.3, 4.4_

- [x] 4. SDK
  - [x] 4.1 `LexiconSdkBuilder.openPacks`; `openFiles` delegates; `sdk.packs`, `sdk.installedLanguages`; strategies and multiword headwords per installed language
    - _Requirements: 4.1, 4.5, 6.2, 6.3_
  - [x] 4.2 SDK tests with two language packs (search, lookup, examples, translations, attribution, hidden Soft_References) and the unchanged single-file path
    - _Requirements: 4.1, 4.4, 4.5, 6.2_

- [x] 5. Catalog and manager
  - [x] 5.1 `PackCatalog.parse` and `plan`
    - _Requirements: 3.2, 3.3_
  - [x] 5.2 `PackManager.install`, `remove`, `installed` on a shared verify-copy-rename helper; `OrphanResolver.resolveAcross`
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_
  - [x] 5.3 Unit tests (checksum, `pack_info` mismatch, dependency refusal, failure keeps the old file) and property test LP7
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_

- [x] 6. Reference_Client
  - [x] 6.1 Widget test: the same entry over one file and over a Pack_Set
    - _Requirements: 4.2_

- [x] 7. Documentation
  - [x] 7.1 ADR 0009; data-architecture, database-schema, sdk-design, future planning, CHANGELOG
    - _Requirements: 7.3_

- [ ] 8. Checkpoint: full suite passes locally and in CI

- [ ] 9. Trial on release 2026.12.10
  - [ ] 9.1 Split into `en-full` and `vi-full`; record sizes, counts, durations and gzip sizes; check row counts and id sets per table against the full file; spot-check SDK reads on both
    - _Requirements: 2.6, 7.2_
  - [ ] 9.2 Record evidence in `docs/implementation-status.md` with a CI run link
    - _Requirements: 7.4_
