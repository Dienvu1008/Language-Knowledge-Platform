# Implementation Plan: Pronunciation audio (PM-2)

Packages: `import_pipeline`, `lexicon_data`, `lexicon_sdk`, `speech_engine` (no change expected), `reference_client`. Property tests use `package:glados` with at least 100 runs and carry `// Feature: pm-2-audio, Property AU<n>: <title>`.

D1 to D10 in `design.md` approved by the user on 2026-12-17.

## Tasks

- [x] 1. Sample check (`import_pipeline/tool/audio_sample.dart`, 2026-12-17, 200 files per language for licenses, about 10 HEAD requests per language for MP3 sizes):

  | | core Words with a recording | files | licenses of the sample | MP3 mean | estimate |
  |---|---|---|---|---|---|
  | en | 15,086 (75.4%) | 18,876 | CC BY-SA 4.0 100, CC BY-SA 3.0 61, CC0 26, CC BY 3.0/4.0 10, PD 3 | 23.3 KB | 430 MB |
  | de | 19,224 (96.1%) | 25,333 | CC BY-SA 4.0 168, CC BY-SA 3.0 16, PD 8, CC BY 2.0 fr 6, CC0 2 | 28.0 KB | 693 MB |
  | zh | 4,801 (24.0%) | 6,525 | CC BY-SA 3.0 us 96, CC BY-SA 4.0 78, CC BY 2.0 fr 22, CC BY-SA 3.0 4 | 21.5 KB | 137 MB |
  | vi | 1,590 (8.0%) | 1,711 | CC0 191, CC BY-SA 3.0 9 | 17.7 KB | 30 MB |

  Every sampled license is allowed. The English sample includes a file of about 30 minutes, so clips need a duration limit.
- [x] 2. Import
  - [x] 2.1 `KaikkiAdapter`: Commons file name and region of each sound, into `release_metadata.sqlite` (`lexeme_audio`)
  - [x] 2.2 Shared-file filter and duration limit in the audio build (D5)
    - _Requirements: 1.1, 1.3_
- [x] 3. Audio build
  - [x] 3.1 Commons license client with batching, cache and User-Agent; property AU1 (license gate)
  - [x] 3.2 MP3 download and ffmpeg re-encoding (mono, 32 kbit/s, approved 2026-12-17) with resumable caches (fakes in tests)
  - [x] 3.3 Pack format 6 with `audio_clip`, tier `audio`, `tool/build_audio_packs.dart`; property AU2
    - _Requirements: 1.2-1.5, 2.1, 2.2_
- [x] 4. SDK and client
  - [x] 4.1 `AudioClip`, `SdkKnowledge.getAudioClips`, `KnowledgePackSet.audioClips`
  - [x] 4.2 `PackAudioProvider` and `LexiconSdkBuilder.withAudioPlayer`; property AU3
  - [x] 4.3 Reference_Client playback (`audioplayers`) and credit; widget test; dependency policy update
    - _Requirements: 2.4, 3.1-3.4_
- [x] 5. Trial: build 2026.12.18, select, split, build four Audio_Packs (`C:\Users\Dienv\lkp-data\trial-2026.12.18.ps1`); property AU4 on the real packs via `compare_packs`; report
  - _Requirements: 2.3, 4.2_
  - The first audio build (2026-12-18) could not download 15,356 English and 1,389 Chinese recordings: the MP3 URL hashed the file name as Wiktionary writes it, while Commons stores the normalized title with the first letter upper-cased. Fixed in `3a25436`, rebuilt with `-AudioOnly` on 2026-12-19; results in `docs/implementation-status.md`.
- [x] 6. Documentation: ADR 0014, sources and licensing, SDK docs, CHANGELOG
  - _Requirements: 4.3_
- [x] 7. Checkpoint: full suite passes locally and in CI; evidence in `docs/implementation-status.md`
