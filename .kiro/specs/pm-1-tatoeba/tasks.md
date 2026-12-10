# Implementation Plan: PM-1 Tatoeba example sentences

Packages: `import_pipeline`, `lexicon_data`, `lexicon_core`, `lexicon_sdk`, `reference_client`.
Property tests use `package:glados` with at least 100 runs and carry
`// Feature: pm-1-tatoeba, Property T<n>: <title>`.

## Tasks

- [ ] 1. Release schema format 2
  - [ ] 1.1 Add `example_link` and `example_translation` with indexes to `knowledge_schema.drift`; add `KnowledgeDatabase.formatVersion = 2`; keep `schemaVersion` 1; regenerate Drift code
    - _Requirements: 3.8, 4.1, 5.1, 5.2_
  - [ ] 1.2 Write `manifest.formatVersion` and the counts `exampleLink`, `exampleTranslation`, `corpusSentencesDropped` in both publishers
    - _Requirements: 5.5, 3.6_

- [ ] 2. Per-record license override
  - [ ] 2.1 Add `RawRecord.licenseId` and `attributionText`; apply them in `attachProvenance` with `_licenseId` and `_attributionText` fields; exclude half-overrides in Validate
    - _Requirements: 2.1, 2.2, 2.3, 2.6, 2.7_
  - [ ] 2.2 Write property test T6
    - _Requirements: 2.1, 2.3, 2.6, 2.7_

- [ ] 3. New record types
  - [ ] 3.1 Add `corpusSentence` and `sentenceTranslation` to `EntityTypes`, `referenceFields`, `buildEntity`, `ValidationState` and Enrich; flush streaming batches before a `corpusSentence`
    - _Requirements: 1.5, 4.2_
  - [ ] 3.2 Unit tests for validation of the new types
    - _Requirements: 1.6, 4.2_

- [ ] 4. `ExampleLinker` and integrity check
  - [ ] 4.1 Implement the linker (lexeme_ci, longest match, exact-then-case-folded, candidate ranking, cap, drop of unlinked sentences, source records and translations)
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 4.2_
  - [ ] 4.2 Implement `checkReleaseIntegrity`
    - _Requirements: 5.6_
  - [ ] 4.3 Wire both into the streaming publisher (`s_corpus`, `s_example_translation`, `temp.corpus`) and the in-memory publisher
    - _Requirements: 3.1, 3.7_
  - [ ] 4.4 Write property tests T1, T2, T3, T4, T5
    - _Requirements: 3.2, 3.3, 3.5, 3.6, 3.7, 4.2, 5.6_

- [ ] 5. `TatoebaAdapter`
  - [ ] 5.1 Implement the adapter and register it as `tatoeba` in `bin/import.dart`
    - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 2.4, 2.5_
  - [ ] 5.2 Unit tests and property test T7
    - _Requirements: 1.3, 1.4, 1.7, 2.4, 2.5_
  - [ ] 5.3 Fixture import (Tatoeba plus Kaikki, `mergeLexemes`) through both pipelines, and a license-gate test
    - _Requirements: 7.1_

- [ ] 6. Checkpoint: the import_pipeline and lexicon_data suites pass; a Kaikki-only build differs only by the new empty tables and `formatVersion`

- [ ] 7. Reading side
  - [ ] 7.1 `ExampleRepository.getTranslations`; linked sentences in `getByLexeme`; table detection for format 1
    - _Requirements: 5.3, 6.1, 6.3_
  - [ ] 7.2 SDK `getExamplesOfLexeme` and `getTranslationsOfExample`; CHANGELOG entry
    - _Requirements: 6.2, 6.4_
  - [ ] 7.3 Reference_Client Examples section with translations and attribution
    - _Requirements: 6.5_
  - [ ] 7.4 Repository tests on format 1 and format 2 databases, SDK tests, widget test
    - _Requirements: 5.3, 5.4, 6.1, 6.2, 6.3, 6.4, 6.5, 7.1_

- [ ] 8. Documentation
  - [ ] 8.1 ADR 0008; update the licensing, import-pipeline, schema and post-MVP docs
    - _Requirements: 7.2_

- [ ] 9. Checkpoint: full suite passes locally and in CI

- [ ] 10. Release build
  - [ ] 10.1 Build config `docs/releases/<version>.build.json`; build the release from the downloaded data; check integrity and counts
    - _Requirements: 7.3_
  - [ ] 10.2 Write the release notes; record PM-1 evidence in `docs/implementation-status.md`
    - _Requirements: 7.3, 7.5_
  - [ ] 10.3 Ask the user to approve the notes before publishing the GitHub release
    - _Requirements: 7.4_
