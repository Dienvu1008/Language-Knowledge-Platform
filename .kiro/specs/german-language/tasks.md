# Implementation Plan: German

Packages: `import_pipeline`, `lexicon_interactive_text`, `lexicon_data`, `lexicon_sdk`,
`reference_client`. Property tests use `package:glados` with at least 100 runs and carry
`// Feature: german-language, Property DE<n>: <title>`.

D1 to D10 in `design.md` approved by the user on 2026-12-12.

## Tasks

- [ ] 1. Sources
  - [ ] 1.1 Check the Deutsch im Blick license on the publisher's site (D3); record the result
  - [ ] 1.2 Kaikki adapter options for the German Wiktionary (part-of-speech map, translation languages, form-of tags); tests on sample entries
    - _Requirements: 1.1-1.4_
  - [ ] 1.3 Tatoeba German (deu, eng-deu, deu-vie); build config 2026.12.14
    - _Requirements: 1.5_

- [ ] 2. Selection config for German; curated list reader for the D3 list if confirmed
  - _Requirements: 2.1-2.3_

- [ ] 3. German text handling
  - [ ] 3.1 `GermanStrategy`, registration for German packs
    - _Requirements: 3.1_
  - [ ] 3.2 `CompoundSplitter` and property test DE1
    - _Requirements: 3.2, 3.5_
  - [ ] 3.3 `SeparableVerbResolver` and property test DE2
    - _Requirements: 3.3_
  - [ ] 3.4 Lookup integration, new match kinds, tests
    - _Requirements: 3.2-3.4_

- [ ] 4. Translations by language
  - [ ] 4.1 `PivotTranslations`, `SdkKnowledge.getTranslationsByLanguage`, property test DE3
    - _Requirements: 4.1-4.4_
  - [ ] 4.2 Reference_Client: grouped translations, Display_Languages, indirect marks; widget tests
    - _Requirements: 4.5_

- [ ] 5. Trial
  - [ ] 5.1 Download dumps and wordfreq `large_de`; build 2026.12.14; select; split into six packs
    - _Requirements: 5.1_
  - [ ] 5.2 Size report, split check, spot check, German latency, en/vi comparison with 2026.12.12
    - _Requirements: 5.2, 6.2_

- [ ] 6. Documentation: ADR 0012; pipeline, sources and licensing, architecture, SDK docs; CHANGELOG
  - _Requirements: 6.3_

- [ ] 7. Checkpoint: full suite passes locally and in CI; evidence in `docs/implementation-status.md`
