# Privacy

Every data flow of an app built on `lexicon_sdk` with the packs bundled (release-readiness R7). The document is a basis for the app owner's privacy policy and for the store forms; the owner checks it again against the final app, since the app adds its own code, plugins and settings. Principles and logging rules: [security-and-privacy.md](security-and-privacy.md).

## Summary
By default nothing leaves the device. The packs are read-only files shipped with the app; the user's data is in the User_Database on the device; the SDK has no network code, no account, no analytics and no telemetry. Cloud TTS, cloud ASR and AI exist only as interfaces: none ships, and each would need recorded consent per provider before any data is sent.

Checked on 2026-12-21 against the code and the Reference_Client builds:
- No runtime package (`lexicon_core`, `lexicon_data`, `lexicon_search`, `lexicon_sdk`, `learning_engine`, `speech_engine`, `ai_engine`, `lexicon_interactive_text`) opens a network connection; only the build tool `import_pipeline` downloads sources, on the developer's machine.
- The release APK requests no permission (`aapt2 dump permissions`): no `INTERNET`, no microphone. `INTERNET` is only in the debug and profile manifests, for Flutter's development tools.
- The macOS release entitlements have the sandbox and no network entitlement, so the app cannot open connections.

## Data flows

| Data | Where it is | Leaves the device? |
|---|---|---|
| Packs (dictionary, recordings, pictures) | App bundle or install directory, read-only | No. They come with the app and are never uploaded. |
| Pack check state (`verificationState`) | App's writable directory: version, file sizes and hashes | No |
| Saved words, Collections, tags, notes | User_Database (`saved_vocabulary_items`, `collections`, `collection_memberships`, `tags`, `notes`) | No, except in a backup or export the user makes (below) |
| Flashcards and reviews | User_Database (`flashcards`, `review_history`, `review_sessions`, `skill_progress`) | Same |
| Lookup history | User_Database (`lookup_history_entries`) | Same |
| Private user dictionary | User_Database (`user_entry`, `user_sense`, `user_translation`, `user_example`) | Same. Never written into a pack and never sent to an AI or speech provider by the SDK ([ADR 0011](adr/0011-user-dictionary.md)). |
| Settings and consent records | User_Database (`user_preferences`, `consent_grants`) | Same |
| Text to speak (device voice) | Passed to the operating system's speech engine | Not by the app. On Android the user's chosen TTS engine may offer network voices that send text to its vendor under that engine's own terms; iOS, macOS and Windows voices are on the device. Linux has no device voice. |
| Recordings of audio packs | Played from the pack; the client writes the clip to the temporary directory to play it | No |
| Microphone audio | Not used: no ASR provider ships, and the Reference_Client asks for no microphone permission | — |
| Logs | `LkpLogger` events `{level, code, context}` in the app's process | No. They never contain notes, recordings or text for cloud processing. Where the app sends them is the app's choice. |

## Backup and export
- `learning.exportBackup()` returns the whole User_Database as bytes, including notes and the private dictionary. The app decides where they go (a file the user picks, a share sheet); the SDK uploads nothing. Tell the user before export that notes are included.
- **Operating system backups.** Android Auto Backup is on by default (the Reference_Client sets no `android:allowBackup`), so files in the app's internal storage, including a User_Database there, go to the user's Google Drive backup and to a new phone. iOS and macOS include the app's container in iCloud or device backups, except `Library/Caches` and files marked as excluded. These are the user's own encrypted backups, run by the OS. The commercial app decides: keep them (users keep their words on a new phone) or exclude the User_Database (`android:fullBackupContent` / `dataExtractionRules` on Android, `isExcludedFromBackup` on Apple). Packs should be excluded either way: they ship with the app and are large.

## If a cloud provider is added later
- Each provider needs a consent grant in `consent_grants` (`grantConsent`); without one the SDK rejects the request before any data is sent (Requirements 9.8, 11.4). The user can withdraw it (`withdrawConsent`).
- ASR: recordings are discarded after processing unless the user turns on retention; retained recordings stay on the device (`speech_engine` `FileRecordingStore`) and can be deleted.
- The store forms below must then be filled again: text, voice or audio sent to the provider is data "collected" (and "shared" if the provider is a third party that is not a service provider).

## Store checklist

### Google Play Data safety
Google's definition: "collect" means transmitting data from the app off the device, including by libraries and SDKs; data "only processed locally on the user's device" need not be disclosed ([Play Console Help, Data safety](https://support.google.com/googleplay/android-developer/answer/10787469), read 2026-12-21).

- [ ] Does the app collect or share any of the required user data types? **No**, with the SDK as it is and no plugin that sends data.
- [ ] Privacy policy URL: required even when no data is collected. Base it on this document.
- [ ] Recheck the app's own plugins (crash reporting, ads, analytics, in-app purchase) and the merged manifest (`aapt2 dump permissions <apk>`); any of them can change the answer.
- [ ] Play Asset Delivery downloads the fast-follow packs from Google Play itself; this is not data the app collects.
- [ ] Data deletion: no account, so nothing to delete on a server; uninstalling removes the User_Database (and its OS backup expires per the OS).

### Apple App Privacy (App Store Connect)
Apple's definition: "collect" means transmitting data off the device in a way that lets the developer or third-party partners access it for longer than needed to serve the request in real time ([App privacy details](https://developer.apple.com/app-store/app-privacy-details/), read 2026-12-21).

- [ ] Privacy label: **Data Not Collected**, with the SDK as it is and no third-party SDK that collects.
- [ ] Privacy manifest (`PrivacyInfo.xcprivacy`): Xcode's privacy report (Product > Archive > Generate Privacy Report) lists the required-reason APIs used by the app and its plugins (for example file timestamps, `UserDefaults`); declare the ones it lists. Tracking: none.
- [ ] No `NSMicrophoneUsageDescription` and no network use unless a provider is added.
- [ ] Same for the Mac App Store (macOS build).

### Microsoft Store and Linux stores
- [ ] Microsoft Store: a privacy policy URL. A desktop (full-trust) MSIX is not limited by capabilities, so the guarantee is the code: no network use in the SDK and the app.
- [ ] Flathub: no `--share=network` in the Flatpak manifest unless a provider is added.
