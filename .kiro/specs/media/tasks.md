# Implementation Plan: Media (illustrations)

Packages: `import_pipeline`, `lexicon_core`, `lexicon_data`, `lexicon_sdk`, `reference_client`. Property tests use `package:glados` with at least 100 runs and carry `// Feature: media, Property ME<n>: <title>`.

Decisions M1 to M9 in `design.md` approved by the user on 2026-12-19.

## Tasks

- [ ] 1. Sample check (`import_pipeline/tool/media_sample.dart`): per language, the number of core Lexemes matched by rules 1 and 2 of M4, by part of speech, and 100 random matches for the user to review; mean minified SVG size. The user decides whether other parts of speech join (M4).
- [ ] 2. Annotations and matching
  - [ ] 2.1 CLDR annotation reader (`annotations`, `annotationsDerived`), exclusions
  - [ ] 2.2 Matching rule M4; property ME1
    - _Requirements: 1.2, 2.1-2.4_
- [ ] 3. Media build
  - [ ] 3.1 Noto Emoji reader and SVG minifier; skip and count missing or broken files
  - [ ] 3.2 Pack format 7 (`media_asset`, `media_data`, `illustration`), tier `media`, `tool/build_media_packs.dart`, `media_report.json`, `catalog.json`; property ME2
    - _Requirements: 1.1, 3.1, 3.2_
- [ ] 4. SDK and client
  - [ ] 4.1 `Illustration`, `KnowledgePackSet.illustrations` and `hasMedia`, `SdkKnowledge.getIllustrations`; property ME3
  - [ ] 4.2 Reference_Client: `flutter_svg`, Credit, licenses entry, `PACKS`; widget test; dependency policy update
    - _Requirements: 1.3, 3.4, 4.1-4.3_
- [ ] 5. Trial: build the four Media_Packs from release 2026.12.18; ME4 via `compare_packs`; report
  - _Requirements: 3.3, 5.2_
- [ ] 6. Documentation: ADR 0015, sources and licensing, SDK docs, CHANGELOG
  - _Requirements: 1.3, 5.3_
- [ ] 7. Checkpoint: full suite passes locally and in CI; evidence in `docs/implementation-status.md`
