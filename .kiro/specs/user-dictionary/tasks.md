# Implementation Plan: Private user dictionary

Packages: `lexicon_core`, `lexicon_data`, `lexicon_search`, `lexicon_sdk`, `reference_client`.
Property tests use `package:glados` with at least 100 runs and carry
`// Feature: user-dictionary, Property UD<n>: <title>`.

D1 to D10 in `design.md` approved by the user on 2026-12-12.

## Tasks

- [ ] 1. Core types
  - [ ] 1.1 `ContentOrigin.userCreated`; the `u-` id helpers; CHANGELOG note on exhaustive switches
    - _Requirements: 2.1, 2.2_

- [ ] 2. Schema version 2
  - [ ] 2.1 `user_entry`, `user_sense`, `user_translation`, `user_example` in `user_schema.drift`; migration step 1 to 2; schema snapshot
    - _Requirements: 6.1, 6.2_
  - [ ] 2.2 Migration test and property test UD5; backup and restore include the tables
    - _Requirements: 6.2, 6.3_

- [ ] 3. Store
  - [ ] 3.1 `UserDictionaryStore` writes with validation, cascade delete and orphaning
    - _Requirements: 1.1-1.6, 5.3_
  - [ ] 3.2 Repository reads over the user tables; provenance of D5
    - _Requirements: 2.2, 3.1_
  - [ ] 3.3 Unit tests; property tests UD2 and UD4
    - _Requirements: 1.1-1.5, 5.3_

- [ ] 4. Layered reads
  - [ ] 4.1 `LayeredRepositories` (routing by prefix, sense order, missing host)
    - _Requirements: 3.1-3.4_
  - [ ] 4.2 Unit tests; property test UD1
    - _Requirements: 3.1-3.4_

- [ ] 5. Search
  - [ ] 5.1 `UserDictionarySearchEngine`; `MultiPackSearchEngine(preferred:)`
    - _Requirements: 4.1-4.3, 4.6_
  - [ ] 5.2 Unit tests; property test UD3
    - _Requirements: 4.1-4.3_

- [ ] 6. SDK
  - [ ] 6.1 `SdkUserDictionary`, `SdkCapability.userDictionary`, wiring in `openFiles` and `openPacks`
    - _Requirements: 1.1-1.4, 6.4_
  - [ ] 6.2 Tokenizer refresh for multiword User_Entries; lookup tests
    - _Requirements: 4.4, 4.5_
  - [ ] 6.3 Learning with User_Senses (save, flashcards, orphaning) through the SDK
    - _Requirements: 5.1-5.3_

- [ ] 7. Benchmark
  - [ ] 7.1 10,000 User_Entries in the benchmark fixture; search and lookup latencies
    - _Requirements: 7.2_

- [ ] 8. Reference_Client
  - [ ] 8.1 Add, edit, delete, "My entry" badge; widget tests
    - _Requirements: 2.3_

- [ ] 9. Documentation
  - [ ] 9.1 ADR 0011; `docs/sdk-design.md`, `docs/database-schema.md`, `docs/data-architecture.md`, `docs/security-and-privacy.md`; CHANGELOG
    - _Requirements: 7.3_

- [ ] 10. Checkpoint: full suite passes locally and in CI; evidence in `docs/implementation-status.md`
