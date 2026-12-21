# Design Document: Release readiness

Status: approved. R1 to R3 and R5 to R8 approved by the user on 2026-12-19; R4 chosen by the user the same day (everything bundled, approach 1), and R5 revised to match.

## Findings (2026-12-19)

- The Reference_Client has no platform folders; it has only run under `flutter test`.
- The workspace uses `sqlite3` 2.9.4 without `sqlite3_flutter_libs`, so no SQLite library with FTS5 is bundled for devices.
- CI runs on Ubuntu only.
- `flutter_tts` supports Android, iOS, macOS, Windows and web, not Linux.
- Pack files carry no list of their sources; the list is only in the manifests and `catalog.json`.
- Sizes (2026.12.18, file / gzip): en-core 433 / 186 MB, zh-core 175 / 77 MB, vi-core 132 MB, de-core 310 MB (gzip not measured); Google Play limits the compressed download of an app bundle to 200 MB, larger apps use Play Asset Delivery.

## Decisions

### R1 Share-alike (decided by the user)
Dictionary packs: CC BY-SA 4.0, attribution to every Data_Source. Audio and media packs: collections, each item under its own license (CC BY-SA, CC BY, CC0, PD, Apache 2.0). The app's own code is a separate work and is not affected. Recorded in ADR 0016 with the note that no legal review was made.

### R2 Sources inside packs
- **(a) A `pack_source` table in every pack (proposed):** name, version, kind, license identifier, license URL, attribution, source URL. The splitter and the audio and media writers fill it from the sources they already put in the manifest; a tool adds it to the 2026.12.18 packs without rebuilding them. The SDK reads it with `hasTable`; packs without it fall back to `source_attribution` and `media_asset`.
- (b) The app reads `catalog.json`: the app must ship the catalog, and a pack copied alone loses its credits.
- (c) Derive only from `source_attribution` and `media_asset`: misses wordfreq, whose Zipf values are in the Chinese packs.

### R3 Credits and license texts in the SDK
`sdk.dataSources` returns `DataSource` values (merged by name and version, with the packs that use each). `package:lexicon_sdk/licenses.dart` holds the license texts that must ship in full (Apache 2.0 with the Noto notice and minification note, Unicode License v3) and the URLs of Creative Commons licenses, which their terms allow to link. The Reference_Client's credits screen uses only these; its own license assets move into the SDK.

### R4 First Release_Bundle (decided by the user, 2026-12-19)
Everything is bundled with the app: the 8 dictionary packs (core and ext), the 4 audio packs and the 4 media packs of release 2026.12.18, about 2.94 GB on disk and about 1.45 GB compressed (de and vi gzip estimated; measured in task 7: 1.46 GB, `docs/releases/2026.12.18-bundle.md`). Downloading packs from inside the app (from the stores' on-demand delivery or from the owner's hosting) is the later step; it stays part of the postponed pack distribution.

Limits checked on 2026-12-19 ([Google Play size limits](https://support.google.com/googleplay/android-developer/answer/9859372)): base module 500 MB, each asset pack 1.5 GB, install-time asset packs and modules 4 GB in total, fast-follow and on-demand packs 30 GB. One asset pack per language fits (the largest, English, is about 550 MB compressed).
- **Android:** one **fast-follow** asset pack per language. Play downloads them right after install and expands them to files in internal storage, so SQLite opens them in place. Install-time packs are not used: their files stay inside the APK, would have to be copied (about 6 GB free needed), and Play needs twice their size free to install or update.
- **iOS:** the packs are resources of the app bundle, opened read-only in place; the app is about 3 GB of the 4 GB limit, and the store warns before a download over mobile data.
- **Windows, macOS, Linux:** the packs are in the installer's data directory.

Every data update needs an app update; a user who learns one language still gets all four.

### R5 Opening Bundled_Packs
Packs that are files on disk (iOS bundle, desktop data directory, Android fast-follow directory) are opened **in place**, read-only; nothing is copied. The SDK checks each file's SHA-256 against the bundled `catalog.json` on the first start of an app version and remembers the result, so a damaged file is reported once and the other packs still open. An app that keeps packs in a writable directory uses `PackManager` as today. Platform guides in `docs/shipping-packs.md`, including the Android fast-follow setup and how the app finds the pack directory (the Play Asset Delivery library gives the path; until a pack is downloaded, its languages report unavailable).

### R6 Platforms
- Platform folders for the five platforms in the Reference_Client (`flutter create --platforms ...`).
- SQLite with FTS5 on every platform: `sqlite3_flutter_libs`, or `sqlite3` 3.x, which bundles SQLite through build hooks. Task 1 builds both on the machines available and picks the one that works on all five; the choice is recorded before the rest.
- CI builds: Linux, Windows, macOS, iOS (`--no-codesign`) and Android (APK), without signing.
- Linux: no native TTS (`flutter_tts` has no Linux implementation). Way A (user, 2026-12-21): the SDK is unchanged; the client registers `NoDeviceVoiceProvider` (no voices, never calls the plugin) through `deviceVoiceProvider()`. Recordings play through the TTS chain as elsewhere; other text fails with `NotFoundError` "No voice is installed", shown as a message. `capability(tts)` stays available. Rejected: way B, an additive SDK API that reports the device voice separately. `audioplayers` needs GStreamer (documented). A Linux voice through `spd-say` is left for later.

### R7 Privacy document
`docs/privacy.md`: nothing leaves the device by default; cloud TTS, ASR and AI only after recorded consent per provider (none ships today); recordings captured for ASR are discarded by default; the User_Database stays on the device and is exported only by the user; no analytics or telemetry. A checklist maps this to the Google Play data-safety form and Apple's privacy labels.

### R8 Quality and versioning
- `PackManager` tests with audio and media packs; widget tests for TTS, save and history.
- The existing benchmark runs on a device from the Reference_Client (a debug screen) and writes results the user sends back.
- The SDK becomes 1.0.0 at the first app release, with a CHANGELOG section; until then 0.9.0. A git tag per SDK version.

## Testing

Unit and property tests for `pack_source` reading and merging (property RR1: merged sources contain every pack's sources once), opening Bundled_Packs (RR2: a damaged or missing pack is reported and the others open; a second start of the same app version reads no file in full), the credits screen (widget test), and the CI platform builds.
