# Implementation Plan: Chinese

Packages: `lexicon_core`, `import_pipeline`, `lexicon_data`, `lexicon_interactive_text`,
`lexicon_search`, `lexicon_sdk`, `reference_client`. Property tests use `package:glados` with at
least 100 runs and carry `// Feature: chinese-language, Property ZH<n>: <title>`.

D1 to D10 in `design.md` approved by the user on 2026-12-14.

## Tasks

- [x] 1. Core types and pinyin
  - [x] 1.1 `LexemeFormKind.traditional` and `romanization` (D1, D3); storage and reading
  - [x] 1.2 Pinyin tone-number to tone-mark conversion and property test ZH2
    - _Requirements: 1.3, 1.4_

- [x] 2. Sources
  - [x] 2.1 Check the sample entries of the three sources (lemma script, forms, pinyin tags)
  - [x] 2.2 `CedictAdapter` and property test ZH3
  - [x] 2.3 Chinese mapping in `KaikkiAdapter` (Simplified lemma, Traditional and pinyin forms)
  - [x] 2.4 Merge key for `zh` (D2)
  - [x] 2.5 Build config 2026.12.16 with Tatoeba `cmn`
    - _Requirements: 1.1-1.7_

- [x] 3. Segmentation
  - [x] 3.1 `ChineseSegmenter` in `lexicon_core` and property test ZH1 (D4, D6)
  - [x] 3.2 Example linker for `zh` with the build's wordfreq file (D7)
  - [x] 3.3 Selection corpus counts and Coverage through Segmentation; `zh` selection config
    - _Requirements: 1.6, 2.1-2.3, 3.1, 3.2_

- [x] 4. Packs
  - [x] 4.1 Pack format 5 with `word_frequency`; `split_release` writes it from the selection (D5)
  - [x] 4.2 `KnowledgePackSet.wordFrequencies`; property ZH5
    - _Requirements: 5.1, 5.2_

- [x] 5. Read time
  - [x] 5.1 `ChineseStrategy`, SDK registration with pack frequencies and user entries
  - [x] 5.2 Lookup by Traditional spelling and character parts (D8); property test ZH4
  - [x] 5.3 Search by Traditional spelling (D9)
  - [x] 5.4 Reference_Client: Traditional spelling and pinyin; widget tests
    - _Requirements: 3.1-3.5, 4.1-4.3_

- [x] 6. Trial
  - [x] 6.1 Download the Chinese dumps, CC-CEDICT, wordfreq `large_zh`, Tatoeba `cmn`; build
    2026.12.16; select; split into eight packs (`C:\Users\Dienv\lkp-data\trial-2026.12.16.ps1`)
  - [x] 6.2 Size report, split check, spot check, latency, en/vi/de comparison with 2026.12.14
    - _Requirements: 5.1-5.3, 6.2_

- [x] 7. Documentation: ADR 0013; pipeline, sources and licensing, architecture, lookup, SDK docs;
  CHANGELOG
  - _Requirements: 6.3_

- [x] 8. Checkpoint: full suite passes locally and in CI; evidence in `docs/implementation-status.md`
