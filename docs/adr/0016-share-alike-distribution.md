# ADR 0016: Share-alike distribution of the data packs

Status: Accepted (decided by the user, 2026-12-19; release-readiness R1)

## Context
The commercial app is a separate app built on `lexicon_sdk`, and it ships the packs of a Dataset_Release with it (release-readiness R4). Most of the dictionary content comes from Wiktionary (through Kaikki.org) and CC-CEDICT under CC BY-SA 4.0, and the vocabulary selection uses wordfreq and the NGSL lists under CC BY-SA 4.0. CC BY-SA requires that adapted material is shared under the same license, with attribution. Platform Requirement 19.6 left this decision to the user before any release.

## Options considered
- **Share-alike:** distribute the dictionary packs under CC BY-SA 4.0 with the attribution of every source; the app's code stays the owner's.
- **Replace the share-alike sources:** use only permissively licensed dictionaries. No source of comparable size and quality exists for the four languages.
- **Ask for a separate license** from the rights holders. Not possible for Wiktionary, whose content has many authors.

## Decision
- The dictionary packs (`<lang>-core`, `<lang>-ext`) are distributed under **CC BY-SA 4.0**, with the attribution of every Data_Source. Anyone who receives the app may extract and reuse the pack data under that license.
- The audio packs and media packs are collections: each recording or picture keeps its own license (CC BY-SA, CC BY, CC0, public domain, Apache 2.0) and credit, stored with it in `media_asset`.
- The app's own code, design and texts are a separate work; the packs are data the app reads, not part of its code, so the share-alike terms do not extend to the code. This is the user's decision based on an engineering reading of the licenses; **no legal review was made**.
- Every pack lists its sources in a `pack_source` table (R2); the SDK returns them (`LexiconSdk.dataSources`) and the license texts that must ship in full (`package:lexicon_sdk/licenses.dart`, R3); an app shows them on a credits screen (the Reference_Client's `CreditsScreen` is the example).

## Consequences
- An app must show the credits screen, link the CC BY-SA 4.0 license, and say that the dictionary data may be reused under it.
- Changes the platform makes to the data (selection, merging, re-encoding recordings, minifying SVGs) are adaptations; the packs say so through their sources and the notices in the license texts.
- If a future source has a non-commercial or no-derivatives license, it cannot be added (unchanged rule of ADR 0010 and later).
- The decision should be revisited if the app's packaging changes in a way that mixes pack data into the app's own copyrighted content.
