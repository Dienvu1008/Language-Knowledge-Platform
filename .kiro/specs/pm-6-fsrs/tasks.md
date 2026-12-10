# Implementation Plan: PM-6 FSRS scheduling

Implementation language: Dart, in `learning_engine` with a small addition to `lexicon_sdk`.
Property tests use `package:glados` with at least 100 runs and carry
`// Feature: pm-6-fsrs, Property N: <title>`.

## Tasks

- [x] 1. Extend `SrsState` with `algorithmData`
  - [x] 1.1 Add `algorithmData` (default `{}`), write it to JSON only when non-empty, parse a missing key as `{}`, reject a non-map, and compare it deeply in `==` and `hashCode`
    - Make `package:collection` a direct dependency of `learning_engine`
    - _Requirements: 4.1, 4.2, 4.3, 4.4_
  - [x] 1.2 Write property test F6: JSON round trip for SM-2 and FSRS-shaped states; MVP SM-2 JSON parses unchanged and re-serializes byte-identically
    - _Requirements: 4.1, 4.2_

- [x] 2. Implement `FsrsAlgorithm`
  - [x] 2.1 Add `FsrsGrade`, `fsrsGradeOf`, `reviewRatingOf`
    - _Requirements: 2.1, 2.2, 2.3_
  - [x] 2.2 Implement the constructor with parameter, retention, step and maximum-interval validation
    - _Requirements: 1.3, 1.4, 1.5, 1.6_
  - [x] 2.3 Implement `initial()` and `schedule()` with the FSRS-6 formulas and phase transitions from the design
    - _Requirements: 1.1, 1.2, 1.6, 1.7, 1.8, 3.1, 3.2_
  - [x] 2.4 Write golden tests from py-fsrs (`test_review_card` intervals, memo state S and D, ten Easy reviews give D = 1)
    - _Requirements: 6.1_
  - [x] 2.5 Write unit tests: rating mapping, validation messages, empty step lists, a shortened step list, `now` before `lastReview`, malformed `algorithmData`, non-FSRS state
    - _Requirements: 1.4, 1.5, 1.6, 1.8, 2.1, 2.2_

- [x] 3. Property tests for `FsrsAlgorithm`
  - [x] 3.1 F1 purity, F2 strictly after `now`, F3 rating monotonicity over reachable states
    - _Requirements: 3.1, 3.2, 3.3_
  - [x] 3.2 F4 retention ordering and F5 bounds over random in-bounds parameter sets
    - _Requirements: 3.4, 1.7_
  - [x] 3.3 Run the platform's Properties 38 and 40 against both algorithms through a shared helper
    - _Requirements: 6.2_

- [x] 4. Implement `SrsDispatcher`
  - [x] 4.1 Route by discriminator, use the default for `initial()`, throw `ArgumentError` for unknown ids
    - _Requirements: 5.1, 5.3_
  - [x] 4.2 Write property test F7: dispatcher with FSRS default equals `Sm2Algorithm` on SM-2 states
    - _Requirements: 5.2_

- [x] 5. Implement `rescheduleFromHistory`
  - [x] 5.1 Add it to `FlashcardService`, `LearningEngine` and `SdkLearning`; replay ordered history and write in one transaction, writing nothing on failure
    - _Requirements: 5.5_
  - [x] 5.2 Write property test F8 and integration tests: mixed SM-2/FSRS deck with the dispatcher on a real User_Database, due filtering (Property 39) with FSRS cards, unknown discriminator returns `ValidationError` and leaves the card unchanged
    - _Requirements: 5.2, 5.3, 5.5, 6.2_

- [x] 6. SDK selection
  - [x] 6.1 Add `SrsAlgorithmChoice` and `LexiconSdkBuilder.withSrsAlgorithm`; default stays SM-2; export `SrsAlgorithmChoice`, `FsrsGrade`, `fsrsGradeOf`, `reviewRatingOf`
    - _Requirements: 5.4_
  - [x] 6.2 Write SDK tests: default builder schedules with SM-2; FSRS choice creates FSRS cards and keeps existing SM-2 cards on SM-2
    - _Requirements: 5.2, 5.4_

- [x] 7. Documentation
  - [x] 7.1 Add `docs/adr/0007-fsrs-alongside-sm2.md`; update `docs/learning-engine.md`, `docs/planning/post-mvp.md` and `docs/implementation-status.md`
    - _Requirements: 6.5_

- [x] 8. Checkpoint: full suite passes locally and in CI
  - Run the layering check, `dart analyze --fatal-infos`, every package's tests and `flutter test` in `reference_client`; record the CI run link in `docs/implementation-status.md`
  - _Requirements: 6.4, 6.5_
