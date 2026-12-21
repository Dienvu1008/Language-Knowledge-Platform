# Requirements Document: Release readiness

## Introduction

Part 4 of the plan: what the platform must provide before a commercial app ships on it. The user decided on 2026-12-19:
- the commercial app is a separate app built on `lexicon_sdk`; the platform provides the API, the data packs, documents and the Reference_Client as a working example;
- target platforms: Android, iOS, Windows, macOS and Linux;
- the first release ships with few languages, bundled with the app (pack distribution stays postponed);
- the dictionary data is distributed share-alike (CC BY-SA 4.0); no legal review is planned.

Decisions R1 to R8 in `design.md` were approved by the user on 2026-12-19; the first release bundles every pack (R4).

Out of scope: the commercial app itself, store accounts, signing and listings; pack download from a server; Korean; new data sources.

## Glossary

- **Data_Source**: One input whose content or values are in a pack (Wiktionary through Kaikki, CC-CEDICT, Tatoeba, wordfreq, Wikimedia Commons, Noto Emoji, Unicode CLDR), with its license and attribution.
- **Bundled_Pack**: A pack file shipped inside the app installer and installed on first start.
- **Release_Bundle**: The set of packs a first release ships (R4).

## Requirements

### Requirement 1: Licensing

1. THE platform SHALL record the share-alike decision in an ADR: the dictionary packs are distributed under CC BY-SA 4.0 with the attribution of every Data_Source; audio and media packs are collections whose items keep their own licenses.
2. EVERY pack SHALL list its Data_Sources (name, version, license identifier, license URL, attribution, source URL) inside the pack file.
3. THE SDK SHALL return the Data_Sources of the open packs, merged and without duplicates.
4. THE SDK SHALL provide the license texts that must ship in full (Apache 2.0 with the Noto notice, the Unicode License) and the URLs of the licenses that may be linked (Creative Commons).
5. THE Reference_Client SHALL show a credits screen built only from the SDK's Data_Sources and license texts.
6. Before a release, the license of every Data_Source SHALL be checked on its official site and the date recorded in `docs/data-sources-and-licensing.md`.

### Requirement 2: Platforms

1. THE Reference_Client SHALL build and start on Android, iOS, Windows, macOS and Linux, with SQLite including FTS5 on each.
2. CI SHALL build the Reference_Client for every platform its runners support (iOS without signing).
3. ON a platform without a native TTS provider, the device voice SHALL offer no voices, speaking a Word without a recording SHALL fail with a "no voice" error the app can show, and recordings of audio packs SHALL still play. The TTS capability stays available because recordings play through it (way A, chosen by the user on 2026-12-21).
4. A manual checklist SHALL cover start, search, lookup, TTS, recording playback and pictures on a real device of each platform; results are recorded per device.

### Requirement 3: Bundled packs

1. THE SDK SHALL open Bundled_Packs in place from a directory with their `catalog.json`, read-only, verifying each file's SHA-256 once per app version; a damaged or missing pack SHALL be reported and SHALL NOT stop the other packs from opening.
2. THE platform SHALL document how an app ships the Release_Bundle on each platform (Android fast-follow asset packs, one per language; iOS bundle resources; desktop installer data directory).

### Requirement 4: Privacy

1. A privacy document SHALL describe every data flow of the platform (what stays on the device, what needs consent, what never leaves), for the app owner's privacy policy and store data-safety forms.

### Requirement 5: Quality and versioning

1. `PackManager` SHALL be tested with audio and media packs (closing audio 2.2 and media 3.2).
2. Widget tests SHALL cover the Reference_Client's TTS, save and history actions (Platform 17.3).
3. The benchmark SHALL be runnable on a real device and its results recorded per device (Platform 5.12, 6.12, 18.9).
4. THE SDK SHALL get a version number and a CHANGELOG section for the first app release; the open gaps in `docs/implementation-status.md` SHALL be updated.
