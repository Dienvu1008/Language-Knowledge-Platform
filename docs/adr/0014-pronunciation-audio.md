# ADR 0014: Pronunciation audio (PM-2)

Status: Accepted (decisions D1 to D10 approved by the user, 2026-12-17)

## Context
Learners want to hear a real speaker say a word; the device voice is a fallback of uneven quality, especially for Vietnamese and Chinese. The Wiktionary dumps the platform imports already name pronunciation recordings on Wikimedia Commons. The app is commercial, so each recording's own license must allow commercial use and its author must be credited. Pack distribution is postponed, so audio must not make the dictionary packs larger.

Spec: `.kiro/specs/pm-2-audio/`.

## Options considered
- **Scope:** core Words; core and ext.
- **Format:** the MP3 transcode Commons serves; the originals (Ogg, Opus, WAV); a smaller re-encoding.
- **Delivery:** optional audio packs per language; recordings inside the dictionary packs.
- **File names:** kept by the import; a separate matcher reading the dumps again.
- **Pack contents:** MP3 bytes in the pack file; MP3 files next to a metadata pack.
- **Playback:** through the app's player; inside the SDK.

## Decision
- **D1** Recordings of core Words of en, vi, de and zh.
- **D2** MP3, re-encoded with ffmpeg to mono, 22.05 kHz, 32 kbit/s, without metadata (option (c) of 2026-12-17): the Commons transcodes are about 110 to 130 kbit/s, more than a one- or two-second word needs, so the packs are about a third of the size.
- **D3** One optional pack per language, `<lang>-audio` (tier `audio`), depending on `<lang>-core`.
- **D4** The Kaikki adapter keeps each entry's recordings (Commons file name and region); the publishers write them to `lexeme_audio(lexeme_id, file, region, rank)` in `release_metadata.sqlite`. The dictionary tables do not change, so the dictionary packs stay as they were.
- **D5** Per core lexeme, at most 3 recordings per region in entry order; a file the dictionary attaches to more than 3 lemmas is dropped (tone samples, "De-der.ogg"), and so is a recording longer than 10 seconds.
- **D6** License, author, size and duration of each file from the Commons API (`prop=imageinfo`, 50 files per request), cached; public domain, CC0, CC BY and CC BY-SA are kept, everything else is skipped and counted.
- **D7** One request at a time with a descriptive User-Agent and a pause; downloads, Commons answers and encodings are cached, so an interrupted build resumes.
- **D8** Pack format 6: `media_asset` (license, credit, Commons page) and `audio_clip(media_asset_id, lexeme_id, region, duration_ms, rank, data)`.
- **D9** `SdkKnowledge.getAudioClips(lexemeId)` returns `AudioClip` values; with `LexiconSdkBuilder.withAudioPlayer(play)` a `PackAudioProvider` is the first slot of the TTS chain and plays a Word's first recording through the app's player, falling back to the other providers.
- **D10** The Reference_Client plays recordings with `audioplayers` (MIT) and shows "Audio (region): author, license, via Wikimedia Commons".

Implementation choices made within the approved design:
- The recordings live in the release metadata rather than in `pronunciation.audio_asset_ref` (D4 as first written): `Pronunciation.ipa` is required, so audio-only rows would have needed a breaking change.
- The recordings field is left out of the content fingerprint, so adding audio does not mark lexemes as updated.
- Recording regions also read tags the IPA mapping does not use (Received-Pronunciation → UK, General-American → US, Germany → DE, Hanoi → Hà Nội, …); IPA regions are unchanged.
- A media asset is one recording of one lexeme (`commons:<file>#<lexeme id>`), so a file shared by up to 3 lemmas is stored once per lexeme.
- The build writes `audio_report.json` and adds the audio packs to the packs' `catalog.json`.

## Consequences
- Coverage follows Wiktionary. In the 2026.12.18 trial, core lexemes with at least one clip: de 95.1% (22,269 of 23,412), en 78.7% (26,289 of 33,404), zh 19.8% (4,243 of 21,449), vi 9.7% (2,392 of 24,768).
- The four audio packs are 521 MB (395 MB gzip); de-audio alone is 251 MB.
- Commons file names must be normalized (first letter upper-cased) before building the upload URL; Wiktionary often writes them in lower case.
- Building audio needs network access to Commons and ffmpeg on the build machine (not in the app).
- Every clip carries its own license and credit; an app that shows a recording must show its credit.
- Media (images, SVG, Lottie) can reuse the per-file license check and the media tables.
