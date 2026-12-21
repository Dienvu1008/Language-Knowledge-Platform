# Implementation Plan: Release readiness

Decisions R1 to R8 in `design.md` approved by the user on 2026-12-19 (R4: everything bundled).

## Tasks

- [x] 1. Platform spike (R6), commit `b1f0c84`, [CI run #45](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/50721310611):
  - Platform folders for the five platforms (`flutter create`, org `io.github.dienvu1008`).
  - Choice: `sqlite3` 3.9.3 (SQLite with FTS5 through build hooks) with drift 2.36. `sqlite3_flutter_libs` 0.6 is an empty package (its own notice), so it was dropped. The Windows build ships `sqlite3.dll`; the FTS5 search tests of `lexicon_search` pass with the bundled library on Windows and in CI on Linux.
  - Built on Windows: Windows debug (needs Developer Mode and NuGet for `flutter_tts`) and Android debug APK. iOS, macOS and Linux builds go to CI in task 4.
  - drift_dev 2.36 failed to parse the first `CREATE TABLE` after a header comment with backticks in `user_schema.drift` and dropped `saved_vocabulary_items` with only a warning; the comment is plain text now.
- [x] 2. Licensing, commit `21ae16c`, [CI run #46](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/50727622210); `pack_source` added to the 16 packs of 2026.12.18 (`C:\Users\Dienv\lkp-data\rr-sources.ps1`), SHA-256 and sizes in `catalog.json` verified against the files
  - [x] 2.1 ADR 0016 (R1)
  - [x] 2.2 `pack_source` in the splitter and the audio and media writers (`lexicon_data/lib/src/pack/pack_source.dart`); `import_pipeline/tool/add_pack_sources.dart` adds it to existing packs and updates their checksums (R2). Dry run on 2026.12.18: 5 to 11 sources per pack, 2 s at most per pack.
  - [x] 2.3 `DataSource` (`lexicon_core`), `LexiconSdk.dataSources()`, `package:lexicon_sdk/licenses.dart`; property RR1 (`lexicon_data/test/pack_source_test.dart`) (R3)
  - [x] 2.4 Reference_Client `CreditsScreen` from the info button; license texts from the SDK (the client's license assets are gone); widget test `credits_screen_test.dart`
  - [x] 2.5 License check of every source on its site, dated in `docs/data-sources-and-licensing.md` (2026-12-21); confirmed by the user the same day. Found: wordfreq's terms ask for SUBTLEX, OpenSubtitles and Google Books credits, now added.
- [x] 3. Bundled packs (R4, R5): `LexiconSdkBuilder.openBundledPacks` over `checkBundledPacks` (`lexicon_data/lib/src/pack/bundled_packs.dart`); property RR2 (`lexicon_data/test/bundled_packs_test.dart`), SDK test `lexicon_sdk/test/bundled_packs_test.dart`; `docs/shipping-packs.md`. On the 16 packs of 2026.12.18 (2.9 GB, Windows SSD): first start 28 s with checksums on 4 isolates (52 s on one), later starts 1.2 s, search works.
- [x] 4. Platforms (R6)
  - [x] 4.1 CI `build` job for linux, apk, windows, macos and ios (`--no-codesign`); `phase-gate` needs it. Commit `7b75efc`, [CI run #48](https://github.com/Dienvu1008/Language-Knowledge-Platform/actions/runs/50742180114): all five builds pass.
  - [x] 4.2 Linux TTS, way A: `NoDeviceVoiceProvider` and `deviceVoiceProvider()` in the client; tests `linux_tts_test.dart` (message on the speaker) and `linux_tts_sdk_test.dart` (recording plays, other words fail with no voice).
  - [x] 4.3 `docs/device-checklist.md`; client `PACK_DIR` opens packs with `openBundledPacks`. Android (SM-N975F, Android 12, 16 packs): first start 45 s, later 1.1 s; found and fixed missing `uses-material-design` (icons drew as CJK glyphs) and doubled IPA slashes. The remaining manual steps (Android steps 5, 7, 8 and vi/de/zh; iOS, macOS, Windows, Linux devices) are recorded in the checklist as they are done; they are release steps, not code.
- [x] 5. `docs/privacy.md` and store checklist (R7): data flows per User_Database table; checked that no runtime package has network code, the release APK requests no permission and the macOS release entitlements have no network; OS backups (Android Auto Backup on by default, iCloud) left to the app owner with the settings; Google Play Data safety and Apple App Privacy definitions cited (read 2026-12-21).
- [x] 6. Quality (R8)
  - [x] 6.1 `lexicon_data/test/pack_manager_audio_media_test.dart`: audio and media packs need core, install with checksum, open, update, keep core from removal, a wrong file keeps the installed one, saved vocabulary untouched (closes pm-2-audio 2.2 and media 3.2).
  - [x] 6.2 `reference_client/test/client_actions_test.dart`: speaker, save to "My words", lookup from an example and reopening from the history, over sample packs and a real User_Database (closes Platform 17.3).
  - [x] 6.3 Benchmark screen (`BENCH=true`): `runDeviceBenchmark` measures search, autocomplete and lookup through the public SDK on the open packs (the client may use only `lexicon_sdk`, so not the fixture benchmark); test `device_benchmark_test.dart`. Galaxy Note10+ result: `reference_client/benchmark/results/device_sm-n975f_2026.12.18.md`. Found: search p95 en 429 ms and de 397 ms missed the 100 ms target on the phone, lookup de p95 65 ms misses 50 ms.
  - [x] 6.4 Cause of the slow search (`lexicon_search/tool/search_profile.dart` times every statement per pack): the spelling-suggestion trigram query let SQLite scan every lexeme of the language and probe the FTS matches (about 500 ms per ext pack). Fixed with `CROSS JOIN` (same rows in the same order, checked on en-ext, en-core, de-ext, vi-core). Phone after the fix: search p95 en 62 ms, de 74 ms. Still open: very common single words ("the" 387 ms, "in" 262 ms, definitions FTS) and lookup de "mit" 67 ms.
- [ ] 7. Release_Bundle of R4: add `pack_source` to its packs, checksums, sizes
- [ ] 8. Versioning, open gaps, implementation status; checkpoint in CI
