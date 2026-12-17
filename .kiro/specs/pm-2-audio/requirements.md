# Requirements Document: Pronunciation audio (PM-2)

## Introduction

PM-2 of `docs/planning/post-mvp.md`: pronunciation recordings from Wikimedia Commons, played offline. The user approved on 2026-12-17: recordings for core Words first, the MP3 format, and separate optional audio packs per language. Media (images, SVG, Lottie; step 5 of the plan) follows this feature and reuses its per-file license handling.

"Platform Requirement N" refers to `.kiro/specs/language-knowledge-platform/requirements.md`, "Packs Requirement N" to `.kiro/specs/language-packs/requirements.md`.

Out of scope:
- Recordings of ext Words (the same tool can add them later).
- Recording or uploading audio, speech recognition, pronunciation assessment.
- Hosting or downloading packs from a server (pack distribution is postponed by the user).
- Images, SVG and Lottie (the Media feature).

## Glossary

- **Recording**: An audio file on Wikimedia Commons that pronounces one word, named by a dictionary entry's `sounds` (for example `En-us-house.ogg`, `LL-Q9199 (vie)-….wav`).
- **Audio_Pack**: A pack file `<lang>-audio` holding the Recordings of one language's core Words with their license and credit.
- **Clip**: One Recording stored in an Audio_Pack, as MP3 with its Lexeme, region and duration.
- **Credit**: The author and license text a Clip must show (CC BY and CC BY-SA require it).

## Requirements

### Requirement 1: Recordings and their licenses

**User Story:** As the app owner, I want every recording to carry its own license and author, so that a commercial app uses only recordings it may use and credits them.

#### Acceptance Criteria

1. THE Import_Pipeline SHALL record the Commons file name of each sound of an entry in the Pronunciation of its Lexeme, with the region from the sound's tags.
2. THE audio build SHALL read each Recording's license, author and size from the Commons API and keep only public domain, CC0, CC BY and CC BY-SA files; every other license SHALL be skipped and counted in the build report.
3. THE audio build SHALL skip a file that the dictionary attaches to more than 3 different lemmas, and keep at most 3 Recordings per Lexeme and region.
4. EVERY Clip SHALL have a non-empty license identifier, Credit and Commons page URL (Platform Requirement 4.2).
5. THE audio build SHALL send a descriptive User-Agent, make one request at a time, cache license answers and downloaded files locally, and resume an interrupted run without repeating finished requests.

### Requirement 2: Audio packs

**User Story:** As a learner, I want to install pronunciation audio for a language only if I want it, so that the dictionary stays small.

#### Acceptance Criteria

1. THE audio build SHALL write one Audio_Pack per language with Recordings, for the core Words of the selection, in MP3.
2. AN Audio_Pack SHALL depend on the core pack of its language and SHALL be installed, verified, updated and removed by `PackManager` like any pack (Packs Requirement 5).
3. THE dictionary packs SHALL keep every row of release 2026.12.16 except for the added Commons file names in `pronunciation.audio_asset_ref`.
4. A Pack_Set without an Audio_Pack SHALL behave as before.

### Requirement 3: Playback

**User Story:** As a learner, I want to hear a real speaker say the word, with the device voice as a fallback.

#### Acceptance Criteria

1. THE SDK SHALL return the Clips of a Lexeme with their bytes, region, duration and Credit.
2. WHEN an Audio_Pack is open and the text to speak is a lemma with a Clip, THE TTS chain SHALL play the Clip through the app's player (local asset first, Platform Requirement 9.2); otherwise, or when playback fails, it SHALL fall back as before (Platform Requirement 9.3).
3. THE SDK and `speech_engine` SHALL not depend on an audio or Flutter package.
4. THE Reference_Client SHALL play the first Clip of the shown region and show its Credit.

### Requirement 4: Tests, trial and documentation

1. Property tests AU1 to AU4 of the design SHALL run at least 100 times each.
2. A trial SHALL build the release and the four Audio_Packs and report Clip counts, skipped licenses, sizes, gzip sizes and playback latency per language.
3. An ADR, the sources and licensing document, the SDK documentation and the CHANGELOG SHALL describe the feature; SDK changes SHALL be additive.
