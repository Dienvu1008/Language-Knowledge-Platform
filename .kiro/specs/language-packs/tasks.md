# Implementation Plan: Language packs

Packages: `lexicon_data`, `lexicon_search`, `import_pipeline`, `lexicon_sdk`, `reference_client`.
Property tests use `package:glados` with at least 100 runs and carry
`// Feature: language-packs, Property LP<n>: <title>`.

## Tasks

- [ ] 1. Pack format
  - [ ] 1.1 Add `pack_info` to the Knowledge_Database schema (format 3, `user_version` stays 1); `PackInfo` type with read and legacy fallback
    - _Requirements: 1.1, 1.2, 6.1_
  - [ ] 1.2 Unit tests: `pack_info` round trip, legacy file gives a `legacy` pack
    - _Requirements: 1.1, 6.1_

- [ ] 2. Splitter
  - [ ] 2.1 Implement `split_release` (tier assignment, per-pack copy rules incl. corpus sentence copies, source records, FTS, `VACUUM`, SHA-256, manifest) and the catalog writer
    - _Requirements: 1.3, 1.4, 1.6, 2.1, 2.2, 2.4, 2.6, 3.1_
  - [ ] 2.2 Implement the Hard_Reference check (exit 65, no catalog)
    - _Requirements: 1.5, 2.5_
  - [ ] 2.3 Unit tests on a fixture: `full`, `core`/`ext`, empty tier, corpus sentence in two tiers, Soft_Reference translation
    - _Requirements: 1.4, 1.5, 2.2_
  - [ ] 2.4 Property tests LP1, LP2, LP3
    - _Requirements: 1.3, 1.4, 1.5, 2.3, 2.4, 2.5_

- [ ] 3. Pack set and composite reads
  - [ ] 3.1 `KnowledgePackSet.open` with validation errors; composite repositories per the design table
    - _Requirements: 4.1, 4.2, 4.4, 4.6, 6.1_
  - [ ] 3.2 `MultiPackSearchEngine` (search and autocomplete merge)
    - _Requirements: 4.3_
  - [ ] 3.3 Property tests LP4, LP5, LP6
    - _Requirements: 4.2, 4.3, 4.4_

- [ ] 4. SDK
  - [ ] 4.1 `LexiconSdkBuilder.openPacks`; `openFiles` delegates; `sdk.packs`, `sdk.installedLanguages`; strategies and multiword headwords per installed language
    - _Requirements: 4.1, 4.5, 6.2, 6.3_
  - [ ] 4.2 SDK tests with two language packs (search, lookup, examples, translations, attribution, hidden Soft_References) and the unchanged single-file path
    - _Requirements: 4.1, 4.4, 4.5, 6.2_

- [ ] 5. Catalog and manager
  - [ ] 5.1 `PackCatalog.parse` and `plan`
    - _Requirements: 3.2, 3.3_
  - [ ] 5.2 `PackManager.install`, `remove`, `installed` on a shared verify-copy-rename helper; `OrphanResolver.resolveAcross`
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_
  - [ ] 5.3 Unit tests (checksum, `pack_info` mismatch, dependency refusal, failure keeps the old file) and property test LP7
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_

- [ ] 6. Reference_Client
  - [ ] 6.1 Widget test: the same entry over one file and over a Pack_Set
    - _Requirements: 4.2_

- [ ] 7. Documentation
  - [ ] 7.1 ADR 0009; data-architecture, database-schema, sdk-design, future planning, CHANGELOG
    - _Requirements: 7.3_

- [ ] 8. Checkpoint: full suite passes locally and in CI

- [ ] 9. Trial on release 2026.12.10
  - [ ] 9.1 Split into `en-full` and `vi-full`; record sizes, counts, durations and gzip sizes; check row counts and id sets per table against the full file; spot-check SDK reads on both
    - _Requirements: 2.6, 7.2_
  - [ ] 9.2 Record evidence in `docs/implementation-status.md` with a CI run link
    - _Requirements: 7.4_
