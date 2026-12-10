# Changelog

All notable changes to `lexicon_sdk` and the internal packages it re-exports. Versioning follows
the policy in [docs/sdk-design.md](../../docs/sdk-design.md). Internal packages are versioned in
lockstep with the SDK.

## Unreleased

### Added
- Tatoeba example sentences (PM-1, ADR 0008):
  - `SdkKnowledge.getExamplesOfLexeme(lexemeId)` returns a lexeme's own examples, then the
    corpus sentences linked to it, by rank.
  - `SdkKnowledge.getTranslationsOfExample(exampleId)` returns translations as example
    sentences in their own language. Use `attributionForSourceRecord` for the credit of each
    sentence.
  - `ExampleRepository.getTranslations` (`lexicon_core`).
  - Knowledge_Database format 2 adds the tables `example_link` and `example_translation`, and
    the manifest field `formatVersion`. Format 1 releases (2026.12.08) still open; the new reads
    then return the old results.
  - `import_pipeline`:
    - `TatoebaAdapter`;
    - per-record license override on `RawRecord`;
    - `corpusSentence` and `sentenceTranslation` record types;
    - `ExampleLinker`;
    - `checkReleaseIntegrity`;
    - the `"sentenceCap"` build option.
- FSRS-6 scheduling (PM-6, ADR 0007):
  - `LexiconSdkBuilder.withSrsAlgorithm(SrsAlgorithmChoice)` chooses the algorithm for new
    flashcards. The default stays `SrsAlgorithmChoice.sm2`.
  - `SdkLearning.rescheduleFromHistory(flashcardId, {fsrs})` converts a card to FSRS by replaying
    its review history, and writes nothing if the replay fails.
  - Newly exported: `FsrsAlgorithm`, `FsrsGrade`, `fsrsGradeOf` and `reviewRatingOf`, which map
    between the 0 to 5 `ReviewRating` and the four FSRS buttons.
- `learning_engine`:
  - `FsrsAlgorithm` and `SrsDispatcher`, which schedules each card by its stored algorithm.
  - `LearningEngine.rescheduleFromHistory`.
  - `SrsState.algorithmData` for algorithm-specific state. It defaults to empty, and SM-2 JSON is
    unchanged.

### Changed
- None for existing consumers. SM-2 stays the default, and no User_Database migration is needed.

### Notes
- Breaking for custom implementations of `ExampleRepository` only, because the interface gained
  `getTranslations`. That is allowed in a pre-1.0 MINOR release.
- Breaking for custom implementations of the `LearningEngine` interface only, because the
  interface gained `rescheduleFromHistory`. That is allowed in a pre-1.0 MINOR release under rule
  2 of the versioning policy. The SDK's own `DefaultLearningEngine` implements it.

## 0.1.0

First version (MVP, tasks 1 to 20 of `.kiro/specs/language-knowledge-platform/tasks.md`):
- `LexiconSdk` and `LexiconSdkBuilder`, with the search, lookup, speech, learning and optional AI
  capabilities.
- Every operation returns `Result<T, LkpError>`.
- Supports Dataset_Release 2026.12.08 (English-Vietnamese).
