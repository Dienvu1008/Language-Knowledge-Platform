# Design Document: Pronunciation audio (PM-2)

Status: approved by the user (D1 to D3 on 2026-12-17, D4 to D10 on 2026-12-17).

## Overview

```mermaid
flowchart LR
  K[Kaikki dumps\nsounds: audio, mp3_url, tags] --> I[import: Commons file name\nin pronunciation.audio_asset_ref]
  I --> R[release 2026.12.18]
  R & S[selection tiers.tsv] --> A[build_audio_packs]
  C[Commons API\nlicense, author, size] --> A
  M[upload.wikimedia.org\nMP3 transcodes] --> A
  A --> P[en-audio, vi-audio, de-audio, zh-audio\ncore Words only]
  P --> SDK[SDK: audio clips per Lexeme,\nlocal-asset TTS slot first]
  SDK --> RC[Reference_Client: play button,\nspeaker credit]
```

The dictionary dumps already name each pronunciation recording on Wikimedia Commons. The release keeps that name; a separate step fetches each file's license and author from the Commons API, downloads the MP3 transcode of the recordings of core Words, and writes one audio pack per language. The SDK plays a recording when one is installed and falls back to the device's TTS otherwise, as the TTS chain already does.

## Decisions

| # | Question | Options | Proposal | Why |
|---|---|---|---|---|
| D1 | Scope | (a) recordings of core Words of en, vi, de, zh; (b) core and ext | **(a)** | Approved by the user (2026-12-17): measure the real size first. ext can follow with the same tool. |
| D2 | Format | (a) the MP3 transcode Commons serves for each file; (b) the original (Ogg Vorbis, Opus, WAV) | **(a)** | Approved (2026-12-17). MP3 plays on Android, iOS, Windows and macOS without extra codecs; Ogg is not supported by the iOS system player. After the sample check (about 1.3 GB for core Words) the user chose to re-encode the transcode with ffmpeg to mono, 22.05 kHz, 32 kbit/s (2026-12-17). |
| D3 | Delivery | (a) a separate pack per language, `<lang>-audio`, depending on `<lang>-core`, installed optionally; (b) inside the dictionary packs | **(a)** | Approved (2026-12-17). Dictionary packs keep their size; a user who needs no audio does not download it. |
| D4 | Where the file names come from | (a) the Kaikki adapter keeps the Commons file name of each sound (a new build of the release); (b) a separate tool reads the dumps again and matches entries to the release's lexemes | **(a)** | The adapter already maps each sound to its lexeme and region; a second matcher would repeat that logic and could drift from it. Cost: one build (about 5 h). *Implementation:* the names go into a `lexeme_audio(lexeme_id, file, region, rank)` table of `release_metadata.sqlite`, not into `pronunciation.audio_asset_ref`: `Pronunciation.ipa` is required, so an audio-only row would need a breaking change, and this way the dictionary packs do not change at all. |
| D5 | Which recordings | (a) per Lexeme, the recordings of its entry, skipping a file that the dumps attach to more than 3 different lemmas (tone samples such as "Vi ngang tone.ogg"), at most 3 per region; (b) every recording | **(a)** | A file shared by many lemmas does not pronounce the word. Three per region covers a male and a female speaker without filling the pack with duplicates. *Implementation:* the filter runs in the audio build over `lexeme_audio`, so the release keeps every name. |
| D6 | License check | (a) query the Commons API (`prop=imageinfo&iiprop=extmetadata|size`, 50 files per request) for `LicenseShortName`, `Artist`, `AttributionRequired`; keep public domain, CC0, CC BY and CC BY-SA; skip anything else and count it; cache the answers in a local file so a rebuild does not ask again; (b) trust the category of the file page | **(a)** | The license is per file and must be recorded per file (Requirement 4.2). NC and ND are excluded as for every source; Commons does not host them, but the check is explicit. |
| D7 | Download | (a) the `mp3_url` of the dump, one request at a time with a descriptive User-Agent and a pause, resumable from a local cache keyed by file name; (b) parallel downloads | **(a)** | Wikimedia's User-Agent and rate policies. An interrupted run resumes without downloading a file twice. |
| D8 | Pack contents | (a) `media_asset` (id, `audio/mpeg`, license, author credit, Commons page URL) and a new table `audio_clip(media_asset_id, lexeme_id, region, duration_ms, data BLOB)`; pack format 6; (b) MP3 files next to a metadata pack | **(a)** | One file per pack: `PackManager` installs and verifies it like any pack (SHA-256), and SQLite reads small blobs (about 20 KB) quickly. `lexeme_id` is a Soft_Reference into the core pack. Format 5 packs and earlier open unchanged. |
| D9 | SDK | (a) `SdkKnowledge.getAudioClips(lexemeId)` returns `AudioClip` values (bytes, region, duration, attribution); a built-in `PackAudioProvider` (a `LocalAudioAssetProvider`) answers `canSpeak` for a lemma with a clip, and the app supplies the player through a callback; (b) the SDK plays audio itself | **(a)** | `speech_engine` and the SDK stay free of audio and Flutter dependencies; the app owns playback. Requirement 9.2 (local asset first) holds without change. |
| D10 | Reference_Client | (a) the speaker button plays the first clip of the shown region with an "Audio: author, license, Wikimedia Commons" line, else device TTS; one audio package (`just_audio` or `audioplayers`, MIT) added; (b) no client change | **(a)** | The credit is required by CC BY and CC BY-SA. The dependency policy test is updated to allow the chosen player. |

## Components

**Import (`import_pipeline`)**
- `KaikkiAdapter`: for each sound with `audio`, the Commons file name and the region from its tags, written by the publisher to `lexeme_audio` in `release_metadata.sqlite` with the final lexeme ids (D4).
- `tool/build_audio_packs.dart --release --selection --cache-dir --out`: reads `lexeme_audio` for the core lexemes, drops shared files (D5), asks Commons for licenses (D6), downloads the MP3s (D7) and writes `<lang>-audio` packs and a catalog entry each (D8).

**Packs (`lexicon_data`)**: format 6 adds `audio_clip`; `KnowledgePackSet.audioClips(lexemeId)`; `PackInfo` gets the tier `audio`.

**SDK (`lexicon_sdk`)**: `AudioClip`, `SdkKnowledge.getAudioClips`, `PackAudioProvider` registered when an audio pack is open, with a `playAudio` callback given to `LexiconSdkBuilder`.

**Reference_Client**: play button and credit (D10).

## Correctness properties

- **AU1 License gate.** For random file metadata, a clip is written only when the license is public domain, CC0, CC BY or CC BY-SA, and every written clip has a non-empty license and credit.
- **AU2 Pack round trip.** For random clips, the bytes, region and credit read through `getAudioClips` equal those written, and the pack's SHA-256 verifies.
- **AU3 TTS order.** With an audio pack open, a lemma with a clip is played from the pack; any other text, or a failing player, falls back to the device TTS (Requirement 9.2, 9.3).
- **AU4 Dictionary packs unchanged.** The dictionary packs of the new release have the same rows as those of 2026.12.16 (example sentences aside, if the Tatoeba data changes).

## Testing and trial

- Unit tests for the sound mapping, the shared-file filter, the license gate, the download cache (with a fake HTTP client) and the pack writer.
- Trial: build the release, select, split, build the four audio packs for core Words; report clip counts, skipped licenses, sizes and gzip sizes per language, playback latency, and check a few words by ear (house, nhà, Haus, 学习).
