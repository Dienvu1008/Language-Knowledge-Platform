# Implementation Plan: Pronunciation audio (PM-2)

Packages: `import_pipeline`, `lexicon_data`, `lexicon_sdk`, `speech_engine` (no change expected), `reference_client`. Property tests use `package:glados` with at least 100 runs and carry `// Feature: pm-2-audio, Property AU<n>: <title>`.

D1 to D10 in `design.md` approved by the user on 2026-12-17.

## Tasks

- [ ] 1. Sample check: count the core Words with Recordings per language and the license mix of a sample through the Commons API; estimate pack sizes before building
- [ ] 2. Import
  - [ ] 2.1 `KaikkiAdapter`: Commons file name and region of each sound in `audioAssetReference`
  - [ ] 2.2 Shared-file filter at publish (D5)
    - _Requirements: 1.1, 1.3_
- [ ] 3. Audio build
  - [ ] 3.1 Commons license client with batching, cache and User-Agent; property AU1 (license gate)
  - [ ] 3.2 MP3 download with resumable cache (fake HTTP client in tests)
  - [ ] 3.3 Pack format 6 with `audio_clip`, tier `audio`, `tool/build_audio_packs.dart`; property AU2
    - _Requirements: 1.2-1.5, 2.1, 2.2_
- [ ] 4. SDK and client
  - [ ] 4.1 `AudioClip`, `SdkKnowledge.getAudioClips`, `KnowledgePackSet.audioClips`
  - [ ] 4.2 `PackAudioProvider` and the `playAudio` callback; property AU3
  - [ ] 4.3 Reference_Client playback and Credit; widget test; dependency policy update
    - _Requirements: 2.4, 3.1-3.4_
- [ ] 5. Trial: build 2026.12.18, select, split, build four Audio_Packs; property AU4 on the real packs via `compare_packs`; report
  - _Requirements: 2.3, 4.2_
- [ ] 6. Documentation: ADR 0014, sources and licensing, SDK docs, CHANGELOG
  - _Requirements: 4.3_
- [ ] 7. Checkpoint: full suite passes locally and in CI; evidence in `docs/implementation-status.md`
