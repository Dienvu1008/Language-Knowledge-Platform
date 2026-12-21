# Shipping packs with an app

How an app built on `lexicon_sdk` ships the packs of a Dataset_Release with its installer and opens them (release-readiness R4, R5). Downloading packs from inside the app is a later step.

## What to ship
One directory with the pack files and their `catalog.json`, as the splitter, `build_audio_packs.dart` and `build_media_packs.dart` write them. For release 2026.12.18 with `pack_source` (16 packs): 2.94 GB on disk, 1.46 GB gzip, measured per file and per language in [releases/2026.12.18-bundle.md](releases/2026.12.18-bundle.md). Ship only the packs listed in `catalog.json`, unchanged: the SDK checks their size and SHA-256.

## Opening them

```dart
final sdk = (await LexiconSdkBuilder()
        .openBundledPacks(
          directory: packDirectory,        // read-only is fine
          appVersion: '1.0.0',             // the app's version
          verificationState: File('$appSupportDir/pack_check.json'),
          userDatabase: File('$appSupportDir/user.sqlite'),
        ))
    .valueOrNull;
for (final p in sdk!.packProblems) {
  // missing, damaged, or needs a pack that is: show "reinstall the app".
}
```

- The packs are opened read-only **in place**; nothing is copied.
- On the first start of an app version, each file is read once to check its SHA-256, on up to 4 isolates. Measured on the 16 packs of 2026.12.18 (2.9 GB, Windows desktop with SSD, `lexicon_sdk/tool/bundle_check.dart`): first start 28 s, later starts 1.2 s. A phone will be slower; show a start screen with progress. The result is stored in `verificationState`; later starts of the same version only compare sizes.
- A missing or damaged pack, and every pack that depends on it (an `ext`, `audio` or `media` pack needs its `core`), is left out and listed in `sdk.packProblems`. The other languages work.
- `verificationState` and `userDatabase` must be in a writable directory of the app (for example `getApplicationSupportDirectory()` of `path_provider`).

## Per platform

| Platform | Where the packs go | Pack directory at run time | Notes |
|---|---|---|---|
| Android | One **fast-follow** asset pack per language (`en`, `vi`, `de`, `zh`), each with that language's packs, plus the `catalog.json` (in every asset pack, or in the base module's assets) | The Play Asset Delivery library returns each asset pack's folder after download (`AssetPackManager.getPackLocation(...).assetsPath()`) | Google Play limits: base module 500 MB, each asset pack 1.5 GB, fast-follow and on-demand packs 30 GB in total. Fast-follow packs download right after install; until one is there, its languages are missing. Do not use install-time packs: their files stay inside the APK and cannot be opened by SQLite in place. Needs a small platform channel (Kotlin) to get the folders. |
| iOS | App bundle resources (a folder reference `packs/` in Xcode) | `NSBundle.mainBundle.resourcePath + "/packs"` | The bundle is read-only; that is fine. The app is about 3 GB of the App Store's 4 GB limit; the store warns before downloading over mobile data. |
| macOS | App bundle resources (`Contents/Resources/packs`) | Same as iOS | Sign and notarize the app with the packs inside. |
| Windows | Installer data directory next to the executable (`data/packs` or a sibling folder) | `File(Platform.resolvedExecutable).parent` + `/packs` | MSIX and Inno Setup both handle files of this size; a Microsoft Store MSIX has a 25 GB limit. |
| Linux | Installation data directory (`/usr/share/<app>/packs`, or `<bundle>/data/packs` in a Flatpak or AppImage) | Relative to the executable, as on Windows | Flathub's limits are per build; a separate data extension keeps app updates small. |

With several pack directories (Android, one per asset pack), merge them: build one `catalog.json` per language at release time, or open the languages' directories and their catalogs one by one and pass all usable files to `openPacks`.

## Updating
A new Dataset_Release ships with a new app version. The new `appVersion` makes the SDK verify the new files once. The User_Database stays; saved items that point at records gone from the new release become orphaned with their snapshots (Platform Requirement 3).
