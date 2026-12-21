# Device checklist

A manual check of the Reference_Client on a real device of each platform before a release (release-readiness R6). CI builds every platform (`build` jobs in `.github/workflows/ci.yml`) but runs nothing on a device. Record one row per device in the results table below.

## Setup
Copy the pack directory of the release (the pack files and `catalog.json`, see `shipping-packs.md`) to a writable folder on the device. Build the client with `--dart-define=PACK_DIR=<folder>`; it then opens the packs with `openBundledPacks`, as a commercial app does, and logs `PACK_DIR opened in <ms> ms` and one `PACK_DIR problem:` line per pack left out.

| Platform | Pack folder | Read the log with | Extra setup |
|---|---|---|---|
| Android | `/sdcard/Android/data/io.github.dienvu1008.reference_client/files/packs` (`adb push`) | `adb logcat -s flutter` | Script: `C:\Users\Dienv\lkp-data\rr-device-android.ps1` (build, install, push, two starts) |
| iOS | App container, via Finder file sharing or a debug build with the folder in the bundle | Xcode console | Signing with a development team |
| Windows | Any folder | `flutter run` console | Developer Mode, NuGet (for `flutter_tts`) |
| macOS | Inside the app container (the app is sandboxed) | `flutter run` console | Signing to run locally |
| Linux | Any folder | `flutter run` console | Runtime: GTK 3 and GStreamer with an MP3 decoder (`gstreamer1.0-plugins-good`, `gstreamer1.0-libav`); build: see the `build (linux)` job |

## Steps
For each language with packs (en, vi, de, zh):

1. **Start.** First start after install: note the open time (all files are checked once). Close and start again: note the time; it should be about a second.
2. **Search.** Type a common word (en `house`, vi `nhà`, de `Haus`, zh `房子`); results appear while typing.
3. **Lookup.** Open a result; senses, examples and forms show. Tap a word in an example; the Lookup sheet opens.
4. **Recording.** Tap the speaker on a word with a recording (en `house`, vi `nhà`, de `Haus`, zh `房子`); the recording plays.
5. **TTS.** Tap the speaker on a word without a recording, or on an example sentence; the device voice speaks it, or a message says no voice is installed. On Linux there is no device voice: the message appears and the recording of step 4 still plays.
6. **Picture.** Open a noun with a picture (en `apple`, vi `táo`, de `Apfel`, zh `苹果`); the picture and its credit show.
7. **Save and history.** Save a sense; it appears under "My words". The history screen lists the looked-up words.
8. **Credits.** The info button opens the credits with the sources of every open pack and the license texts.
9. **Benchmark.** In a build with `--dart-define=BENCH=true`, the speed button opens the benchmark screen: enter the device, tap Run (about 3 minutes with the four languages). The report shows on screen (copy button) and in the log as lines starting with `BENCH`. Save it as `packages/reference_client/benchmark/results/device_<model>_<release>.md`. On Windows read the log with `adb exec-out logcat -d -s flutter > file`; PowerShell pipes break the UTF-8 of Vietnamese and Chinese inputs.

## Results

| Date | Device | OS | Client commit | Packs | First start | Later start | Steps passed | Notes |
|---|---|---|---|---|---|---|---|---|
| 2026-12-21 | Samsung Galaxy Note10+ (SM-N975F), release APK | Android 12 | task 4 part A | 16 packs of 2026.12.18 (2.9 GB, `adb push` about 20 MB/s) | 45 s (splash screen only) | 1.1 to 1.2 s | 1, 2, 3, 4, 6 for en | Found and fixed: icons drew as CJK glyphs (`uses-material-design` missing); IPA shown as `//...//`. Open: en `house` lists about 25 IPA variants without region labels. Steps 5, 7, 8 and vi, de, zh to do by hand. |
| 2026-12-21 | Same, release APK with `BENCH=true` | Android 12 | task 6 | Same | 1.2 to 1.4 s | — | 9 | First run: search p95 **en 429 ms and de 397 ms (target 100)**, slowest "the" 759 ms, "eine" 417 ms. |
| 2026-12-21 | Same | Android 12 | task 6.4 (trigram `CROSS JOIN`) | Same | 1.2 s | — | 9 | [Benchmark](../packages/reference_client/benchmark/results/device_sm-n975f_2026.12.18.md): search p95 en 62 ms, de 74 ms, vi 27 ms, zh 9 ms; autocomplete ≤ 3.5 ms; lookup p95 15 to 33 ms, **de 62 ms (target 50)**. Still slow: "the" 387 ms, "in" 262 ms. |
| 2026-12-21 | Same | Android 12 | task 6.5 (unranked common definitions, `media_link` once) | Same | 1.2 s | — | 9 | Search p95 en 57 ms, de 72 ms, vi 28 ms, zh 11 ms; slowest en 69 ms, de 79 ms. Lookup p95 en 20 ms, vi 12 ms, zh 24 ms, **de 51.9 ms** ("mit" 57 ms). |
