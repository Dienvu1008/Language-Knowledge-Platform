# Implementation Plan: Media (illustrations)

Packages: `import_pipeline`, `lexicon_core`, `lexicon_data`, `lexicon_sdk`, `reference_client`. Property tests use `package:glados` with at least 100 runs and carry `// Feature: media, Property ME<n>: <title>`.

Decisions M1 to M9 in `design.md` approved by the user on 2026-12-19.

## Tasks

- [x] 1. Sample check (`import_pipeline/tool/media_sample.dart`, `C:\Users\Dienv\lkp-data\media-sample.ps1`, 2026-12-19). Noto `v2026-09-24-unicode18_0` keeps its SVGs in `2D/svg` (3,750 files) and flags in `third_party/region-flags/svg`. Second run, before the revisions of M4:

  | | en | vi | de | zh |
  |---|---|---|---|---|
  | Lexemes with a picture | 596 (1.8%) | 416 (1.7%) | 576 (2.5%) | 437 (2.0%) |
  | by name / head / flag | 433 / 137 / 26 | 323 / 72 / 21 | 464 / 87 / 25 | 393 / 37 / 7 |
  | Emoji with Noto artwork | 622 of 622 | 431 of 431 | 579 of 579 | 446 of 446 |
  | SVG total (mean 10.6 to 11.9 KB) | 6.3 MB | 4.9 MB | 6.3 MB | 4.9 MB |

  The first run's keyword rule matched 1,404 English nouns, about half wrongly. The user approved the revised M4 (name rule, head rule for German only, flags to proper names case-sensitively, nouns only, homographs to the Lexeme with most senses).
- [x] 2. Annotations and matching (`import_pipeline/lib/src/media/emoji.dart`)
  - [x] 2.1 CLDR annotation reader (`annotations`, `annotationsDerived`), `emoji-test.txt` groups, exclusions
  - [x] 2.2 Matching rule M4; property ME1 (`test/media_build_test.dart`)
    - _Requirements: 1.2, 2.1-2.4_
- [x] 3. Media build
  - [x] 3.1 Noto Emoji reader (`2D/svg`, region flags, Windows symlink files) and SVG minifier; skip and count missing or broken files
  - [x] 3.2 Pack format 7 (`media_asset`, `media_data`, `illustration`), tier `media`, `tool/build_media_packs.dart`, `media_report.json`, `catalog.json`; property ME2 (`lexicon_data/test/property_media_pack_test.dart`)
    - _Requirements: 1.1, 3.1, 3.2_
- [x] 4. SDK and client
  - [x] 4.1 `Illustration`, `KnowledgePackSet.illustrations` and `hasMedia`, `SdkKnowledge.getIllustrations`; property ME3 (`lexicon_sdk/test/media_test.dart`)
  - [x] 4.2 Reference_Client: `flutter_svg` 2.5.1, Credit, licenses button and assets; widget test `media_client_test.dart`; dependency policy update. Media packs open through the existing `PACKS` define.
    - _Requirements: 1.3, 3.4, 4.1-4.3_
- [x] 5. Trial (`C:\Users\Dienv\lkp-data\media-trial.ps1`, 2026-12-19): build 26 s; ME4 by SHA-256 of the 12 existing packs instead of `compare_packs` (stricter: the files are byte-identical); results in `docs/implementation-status.md`
  - _Requirements: 3.3, 5.2_
- [x] 6. Documentation: ADR 0015, sources and licensing, SDK docs, CHANGELOG
  - _Requirements: 1.3, 5.3_
- [x] 7. Checkpoint: full suite passes locally (`C:\Users\Dienv\lkp-data\finish-media.ps1`) and in CI ([run #43](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/50465472690), commit `594b339`); evidence in `docs/implementation-status.md`
