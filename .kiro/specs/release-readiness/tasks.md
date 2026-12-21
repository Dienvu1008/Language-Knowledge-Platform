# Implementation Plan: Release readiness

Decisions R1 to R8 in `design.md` approved by the user on 2026-12-19 (R4: everything bundled).

## Tasks

- [x] 1. Platform spike (R6), commit `b1f0c84`, [CI run #45](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/50721310611):
  - Platform folders for the five platforms (`flutter create`, org `io.github.dienvu1008`).
  - Choice: `sqlite3` 3.9.3 (SQLite with FTS5 through build hooks) with drift 2.36. `sqlite3_flutter_libs` 0.6 is an empty package (its own notice), so it was dropped. The Windows build ships `sqlite3.dll`; the FTS5 search tests of `lexicon_search` pass with the bundled library on Windows and in CI on Linux.
  - Built on Windows: Windows debug (needs Developer Mode and NuGet for `flutter_tts`) and Android debug APK. iOS, macOS and Linux builds go to CI in task 4.
  - drift_dev 2.36 failed to parse the first `CREATE TABLE` after a header comment with backticks in `user_schema.drift` and dropped `saved_vocabulary_items` with only a warning; the comment is plain text now.
- [ ] 2. Licensing
  - [x] 2.1 ADR 0016 (R1)
  - [x] 2.2 `pack_source` in the splitter and the audio and media writers (`lexicon_data/lib/src/pack/pack_source.dart`); `import_pipeline/tool/add_pack_sources.dart` adds it to existing packs and updates their checksums (R2). Dry run on 2026.12.18: 5 to 11 sources per pack, 2 s at most per pack.
  - [x] 2.3 `DataSource` (`lexicon_core`), `LexiconSdk.dataSources()`, `package:lexicon_sdk/licenses.dart`; property RR1 (`lexicon_data/test/pack_source_test.dart`) (R3)
  - [x] 2.4 Reference_Client `CreditsScreen` from the info button; license texts from the SDK (the client's license assets are gone); widget test `credits_screen_test.dart`
  - [ ] 2.5 License check of every source on its site, dated in `docs/data-sources-and-licensing.md` (2026-12-21); waits for the user's confirmation. Found: wordfreq's terms ask for SUBTLEX, OpenSubtitles and Google Books credits, now added.
- [ ] 3. Bundled packs: open in place from a directory and its `catalog.json`, checksum once per app version; property RR2 (a damaged pack is reported, the others open; a second start re-reads nothing); `docs/shipping-packs.md` (R4, R5)
- [ ] 4. Platforms: CI build jobs; Linux TTS unavailable; device checklist (R6)
- [ ] 5. `docs/privacy.md` and store checklist (R7)
- [ ] 6. Quality: `PackManager` tests for audio and media packs; widget tests for TTS, save, history; device benchmark screen (R8)
- [ ] 7. Release_Bundle of R4: add `pack_source` to its packs, checksums, sizes
- [ ] 8. Versioning, open gaps, implementation status; checkpoint in CI
