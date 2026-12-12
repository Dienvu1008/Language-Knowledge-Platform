# Implementation Plan: Vocabulary selection and size reduction

Packages: `import_pipeline`, `lexicon_data`, `lexicon_search`, `lexicon_sdk`.
Property tests use `package:glados` with at least 100 runs and carry
`// Feature: vocabulary-selection, Property VS<n>: <title>`.

Implementation notes:
- Sense tags are stored per sense (`senseTags`, a list of tag lists) so that the demotion rule can
  ask whether every sense carries a tag, also after lexemes are merged.
- Form-of senses tagged obsolete, archaic, dialectal, nonstandard, rare, abbreviation, acronym,
  initialism or clipping add no form: their target is a different word.
- A corpus count needs at least `minCount` (default 3) occurrences to count as a signal, so a small
  corpus does not lift rare words.

## Tasks

- [x] 1. Measure first
  - [x] 1.1 `tool/size_report.dart` (dbstat or estimate); run on 2026.12.10 and its packs
    - _Requirements: 5.2_

- [x] 2. Forms and metadata in the import
  - [x] 2.1 Kaikki adapter: sense `tags`, `formOf`, entry `forms`, `formOfOnly`, `properNoun`
    - _Requirements: 4.1, 4.2_
  - [x] 2.2 `FormLinker` in both publishers; `ExampleLinker` matches forms
    - _Requirements: 4.1, 4.3, 4.4, 4.5, 4.6_
  - [x] 2.3 `release_metadata.sqlite`; delete unreferenced source records
    - _Requirements: 5.1_
  - [x] 2.4 Unit tests and property test VS4
    - _Requirements: 4.1-4.6, 5.1_

- [x] 3. Selector
  - [x] 3.1 cBpack reader, signals (wordfreq, wordfreq-syllables, corpus, translation bonus), rules, license gate
    - _Requirements: 1.1, 2.1, 2.5, 2.6_
  - [x] 3.2 Tier placement, `tiers.tsv`, report with Coverage
    - _Requirements: 1.2, 2.2, 2.3, 2.4, 2.7, 7.1_
  - [x] 3.3 CLI `select_vocabulary`, unit tests, property tests VS1 and VS2
    - _Requirements: 2.1-2.7, 7.2_

- [x] 4. Splitter tier `none`
  - [x] 4.1 Tier `none`, `compareSplit` against a selection, catalog `sources`
    - _Requirements: 3.1-3.5, 1.2_
  - [x] 4.2 Unit tests and property test VS3
    - _Requirements: 3.1-3.4_

- [x] 5. Search skips packs of other languages
  - [x] 5.1 `MultiPackSearchEngine` languages, `openPacks` wiring, property test VS5
    - _Requirements: 6.1_

- [x] 6. Attribution storage decision
  - [x] 6.1 After task 8.2, apply D9: record "not needed" or implement format 4 with its own tests
    - Source records took 37.4% of en-core, so format 4 is implemented (`source_attribution`,
      `pack_attribution_test.dart`, shared texts in the LP property fixtures).
    - _Requirements: 5.3, 5.4_

- [x] 7. Documentation
  - [x] 7.1 ADR 0010; import pipeline, sources and licensing, data architecture; CHANGELOG
    - _Requirements: 1.3, 7.4_

- [ ] 8. Trial
  - [x] 8.1 Download and record the inputs (wordfreq, NGSL lists) with their licenses
    - _Requirements: 1.1, 1.3_
  - [x] 8.2 Rebuild as 2026.12.12; select en and vi; split; size report; split check; spot check and Vietnamese timing
    - The first run led to the approved tuning (phrases, proper nouns, tie-break) and to
      format 4; the second to "fewer parts first" and the `vulgar`/`offensive` demotion; one
      run was mixed with a concurrent one and discarded; the 2026-12-12 run is the recorded one.
    - _Requirements: 6.2, 7.3_
  - [x] 8.3 Record evidence in `docs/implementation-status.md` with a CI run link
    - _Requirements: 7.3_

- [x] 9. Checkpoint: full suite passes locally and in CI
