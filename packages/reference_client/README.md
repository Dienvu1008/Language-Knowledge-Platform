# reference_client

The Reference_Client of the Language Knowledge Platform: a Flutter app that uses only `lexicon_sdk` (search, lookup, entries with translations, examples, recordings and pictures, saved words, history). It is the working example for apps built on the SDK, not the commercial app.

Platforms: Android, iOS, Windows, macOS and Linux (release-readiness R6). SQLite with FTS5 comes from `package:sqlite3` 3.x through build hooks; no platform setup is needed. Linux has no device voice (`flutter_tts` does not support it): the client uses `NoDeviceVoiceProvider`, recordings of audio packs still play (`audioplayers` needs GStreamer), and other words show "No voice is installed".

Run with packs:

```
flutter run -d windows --dart-define=PACKS=C:/packs/knowledge_en-core_2026.12.18.sqlite;C:/packs/knowledge_en-audio_2026.12.18.sqlite
flutter run -d windows --dart-define=PACK_DIR=C:/packs
```

`PACKS` lists pack files separated by `;`. `PACK_DIR` is a directory with the packs and their `catalog.json`, opened with `openBundledPacks` as a commercial app does (`APP_VERSION`, `PACK_STATE` optional); see `docs/device-checklist.md`. Without either the app starts with search and lookup unavailable.
