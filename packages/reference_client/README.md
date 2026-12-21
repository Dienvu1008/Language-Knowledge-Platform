# reference_client

The Reference_Client of the Language Knowledge Platform: a Flutter app that uses only `lexicon_sdk` (search, lookup, entries with translations, examples, recordings and pictures, saved words, history). It is the working example for apps built on the SDK, not the commercial app.

Platforms: Android, iOS, Windows, macOS and Linux (release-readiness R6). SQLite with FTS5 comes from `package:sqlite3` 3.x through build hooks; no platform setup is needed. Linux has no device voice (`flutter_tts` does not support it); recordings of audio packs still play there (`audioplayers` needs GStreamer).

Run with packs:

```
flutter run -d windows --dart-define=PACKS=C:/packs/knowledge_en-core_2026.12.18.sqlite;C:/packs/knowledge_en-audio_2026.12.18.sqlite
```

`PACKS` lists pack files separated by `;`. Without it the app starts with search and lookup unavailable.
