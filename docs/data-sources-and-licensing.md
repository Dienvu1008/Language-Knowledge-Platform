# Data Sources and Licensing

Assessment of the five candidate sources (Requirements 4.10, 4.11). Licensing statements should be re-verified against each source's current terms before any import. This document is an engineering assessment, not legal advice.

| Source | License | Attribution duty | Quality | Language coverage | Field mapping | Provenance capture |
|---|---|---|---|---|---|---|
| Wiktionary (raw dumps) | CC BY-SA 4.0 and GFDL (dual) | Credit "Wiktionary contributors" with a link to the article or history for edited content | High for English, variable depth for Vietnamese-as-target glosses | Broad. The English edition documents many languages' vocabulary, including Vietnamese translations | Raw wikitext needs parsing, so it is not used directly. Consumed via Kaikki/Wiktextract | `ContentOrigin.imported`, source "wiktionary", license "CC-BY-SA-4.0" |
| Kaikki / Wiktextract | Inherits Wiktionary's CC BY-SA 4.0 / GFDL | Same as Wiktionary. Kaikki asks for credit to both Wiktionary and the Wiktextract project | High. Structured JSON with senses, forms, pronunciations and translations already parsed | Processes the English Wiktionary edition, covering Vietnamese headwords and EN to VI / VI to EN glosses | Maps near 1:1 to `Lexeme`, `WordSense`, `Translation`, `Pronunciation`. **Primary MVP adapter** | Per-record source URL and dump date stored as `importTimestamp` / `datasetVersion` |
| Wikidata Lexemes | CC0 (data) | None required. Crediting Wikidata is good practice | Structured but sparser lexical coverage than Wiktextract for Vietnamese | Broad, uneven depth per language | Lexeme/Sense/Form maps conceptually to core types but needs its own adapter. Good source for `WordRelation` | `ContentOrigin.imported`, license "CC0-1.0" |
| Tatoeba | CC BY 2.0 FR (sentences), with per-sentence contributor attribution | Retain per-sentence attribution | High for common vocabulary. Example sentences only, no definitions | Strong English, growing Vietnamese sentence pairs | `ExampleSentence`, plus `Translation` when a Vietnamese pair exists | Per-sentence `ProvenanceRecord` with contributor name as attribution text |
| Wikimedia Commons | Mixed per file (CC BY-SA, CC BY, public domain) | File-specific attribution, captured per asset | Audio coverage varies per headword | Limited Vietnamese audio | `Pronunciation.audioAssetReference` / `MediaAsset` | Per-file license id and attribution captured individually before any import |

## MVP decision (Requirement 4.12)
Kaikki/Wiktextract is the sole source for the first Dataset_Release. It already provides parsed senses, forms, pronunciations and translations under one CC BY-SA 4.0 obligation, which keeps per-record licensing simple. Tatoeba and Wikimedia Commons are the first two post-MVP additions. Each needs its own `ImportAdapter` and `SourceLicenseManifest` entry before any import, with no change to the pipeline stages.

## Tatoeba (PM-1)
Implemented by `TatoebaAdapter` ([ADR 0008](adr/0008-tatoeba-example-sentences.md)). The user approved combining it with the CC BY-SA 4.0 release on 2026-12-10.
- **Source-level license:** `CC-BY-2.0-FR` with a general Tatoeba credit. This satisfies the license gate.
- **Per-sentence license and credit:** each sentence carries its own values in `source_record`.
  - Sentences listed in the CC0 export get `CC0-1.0` and the credit `Tatoeba sentence #<id> (<url>), CC0 1.0.`
  - All others get `CC-BY-2.0-FR` and the credit `Tatoeba sentence #<id> by <username> (<url>), CC BY 2.0 FR.` When no username is recorded, the credit names "Tatoeba contributors".
- **Sharing terms:** CC BY 2.0 FR and CC0 content can be included in the CC BY-SA 4.0 Knowledge_Database, provided each sentence keeps its attribution. This is an engineering assessment, not legal advice.
- **Not imported:** Tatoeba audio. Each audio file has its own license, and audio belongs to PM-2.

## German (step 4)
Added for Dataset_Release 2026.12.14 ([ADR 0012](adr/0012-german.md)). The app is commercial, so only sources without NC or ND terms are used.
- **German Wiktionary** via Kaikki (`kaikki-dewiktionary`, raw Wiktextract data, dump of 2026-12-01): CC BY-SA 4.0, same credit as the English edition. Gives German definitions and translations into Vietnamese and English, linked to senses by `sense_index`.
- **English Wiktionary's German entries** via Kaikki (`kaikki.org-dictionary-German.jsonl`, part of `kaikki-enwiktionary`): CC BY-SA 4.0. Gives English glosses of German words. The English entries' translations into German are imported too; they carry the indirect translations.
- **Tatoeba German sentences** (`deu`), with links to English and Vietnamese sentences: CC BY 2.0 FR, CC0 where listed, credited per sentence as above.

Selection inputs for German, used only to choose Words:

| Input | License | Attribution |
|---|---|---|
| wordfreq `large_de` (Robyn Speer) | CC BY-SA 4.0 | "wordfreq by Robyn Speer (https://github.com/rspeer/wordfreq)" |
| Deutsch im Blick vocabulary (Zsuzsanna Abrams, COERLL, University of Texas at Austin), from the ghrgriner/deutsch-im-blick deck | CC BY 4.0 (book), CC BY-SA 4.0 (deck) | Named in `selection_sources.json` and in each pack manifest |

- The COERLL page states "License: CC-BY"; the deck's repository states CC BY-SA 4.0 as a derivative. Checked on 2026-12-12.
- Rejected: the Goethe-Institut word lists (copyrighted) and IDS DeReWo/DeReKo frequency lists (CC BY-NC).

## Chinese (step 4)
Added for Dataset_Release 2026.12.16 ([ADR 0013](adr/0013-chinese.md)). Only sources without NC or ND terms are used.
- **CC-CEDICT** (MDBG export `cedict_1_0_ts_utf-8_mdbg.txt.gz`, downloaded 2026-12-14): CC BY-SA 4.0. Credit: "CC-CEDICT (https://www.mdbg.net/chinese/dictionary?page=cc-cedict). Licensed under CC BY-SA 4.0." Gives Traditional and Simplified spellings, pinyin and English glosses.
- **Chinese Wiktionary** via Kaikki (`kaikki-zhwiktionary`, raw Wiktextract data, dump of 2026-12-01): CC BY-SA 4.0, same credit as the English edition. Gives Chinese definitions and translations.
- **English Wiktionary's Chinese entries** via Kaikki (`kaikki.org-dictionary-Chinese.jsonl`, part of `kaikki-enwiktionary`): CC BY-SA 4.0. Gives English glosses; the English entries' translations into Mandarin carry the indirect translations.
- **Tatoeba Mandarin sentences** (`cmn`), with links to English, Vietnamese and German sentences: CC BY 2.0 FR, CC0 where listed, credited per sentence as above.

Selection input for Chinese, also used for segmentation (its Zipf values are copied into the `word_frequency` table of the Chinese packs):

| Input | License | Attribution |
|---|---|---|
| wordfreq `large_zh` (Robyn Speer) | CC BY-SA 4.0 | "wordfreq by Robyn Speer (https://github.com/rspeer/wordfreq)" |

- No HSK list is used: none with a license that allows commercial use was found (decided 2026-12-14).

## Pronunciation recordings (PM-2)
Added with the audio packs of release 2026.12.18 ([ADR 0014](adr/0014-pronunciation-audio.md)).
- **Wikimedia Commons recordings** named by the Wiktionary entries (Kaikki `sounds[].audio`): each file has its own license, read from the Commons API (`LicenseShortName`, `Artist`). Only public domain, CC0, CC BY and CC BY-SA files are used; every other license is skipped and counted in `audio_report.json`. In the sample of 2026-12-17 every file had an allowed license (mostly CC BY-SA 3.0/4.0, CC0, CC BY 2.0 fr).
- **Credit:** each clip stores "author, license, via Wikimedia Commons" and its Commons page; the app shows it with the recording (CC BY and CC BY-SA require it).
- **Changes:** the recordings are re-encoded (mono, 32 kbit/s MP3). CC BY-SA 4.0 and earlier versions treat this as an adaptation; the clips stay under their own licenses. This is an engineering assessment, not legal advice.
- **Access:** one request at a time with a User-Agent naming the project and a contact address, as Wikimedia's API and User-Agent policies ask.

## Illustrations (Media)
Added with the media packs of release 2026.12.18 ([ADR 0015](adr/0015-media-illustrations.md)). The build reads local copies; nothing is fetched at build or run time.

| Input | Version | License | Use |
|---|---|---|---|
| Noto Emoji artwork, `2D/svg` | tag `v2026-09-24-unicode18_0` | Apache 2.0 (`2D/svg/LICENSE`) | SVG pictures, stored in the packs (minified) |
| Noto Emoji flags, `third_party/region-flags/svg` | same tag | Public domain or exempt from copyright | Flag pictures for country names |
| Unicode CLDR annotations | CLDR 49.0.0 | Unicode License v3 | Emoji names per language, to match pictures to Words; not stored in the packs |
| Unicode `emoji-test.txt` | Emoji 18.0 | Unicode License v3 | Which characters are emoji, and their groups |

- **Noto license:** since 2024-07-29 the repository's root `LICENSE` is the SIL OFL 1.1 of the fonts, while the README says "most image resources" are Apache 2.0. The artwork folder carries its own Apache 2.0 notice, which is what applies to the SVGs. Re-check before publishing.
- **Obligations:** Apache 2.0 needs a copy of the license with the app and a notice that the files were changed (the build minifies them). The Reference_Client ships both on its licenses page (`assets/licenses/noto-emoji.txt`); every picture's credit ends with "(minified)". The Unicode License needs its notice with the app (`assets/licenses/unicode-cldr.txt`).
- **Not used:** Noto Animated Emoji (Lottie): no license is published for them ([noto-emoji#553](https://github.com/googlefonts/noto-emoji/issues/553)); ARASAAC and Sclera pictograms (non-commercial).

## Vocabulary selection inputs
Used only to choose which Words go into the core and ext packs ([ADR 0010](adr/0010-vocabulary-selection.md)). None of their content is copied into a pack. The product is commercial, so `select_vocabulary` rejects any input whose license contains NC or ND, and only accepts CC0, CC BY, CC BY-SA, MIT, Apache 2.0, BSD and ODbL.

| Input | License | Attribution |
|---|---|---|
| wordfreq `large_en`, `small_vi` (Robyn Speer) | CC BY-SA 4.0 | "wordfreq by Robyn Speer (https://github.com/rspeer/wordfreq)" |
| NGSL 1.2, NAWL 1.2 (Browne, Culligan, Phillips) | CC BY-SA 4.0 | Named in `selection_sources.json` and in each pack manifest |
| TSL 1.2, BSL 1.2 (Browne, Culligan) | CC BY-SA 4.0 | Same |
| Tatoeba sentence counts | CC BY 2.0 FR | "Sentences from Tatoeba (https://tatoeba.org), CC BY 2.0 FR." |

- The licenses are as the user downloaded the files on 2026-12-11. Re-check them on the sources' sites before publishing.
- Each pack manifest lists these inputs under `sources`, so the app's credits screen can show them.
- Lists that are free only for non-commercial use, such as SUBTLEX and COCA, are not used.

## License check before release (release-readiness task 2.5)
Checked on each source's site on 2026-12-21; the user confirms the list before a release.

| Source | Checked at | Terms found | Matches what the packs record |
|---|---|---|---|
| Wiktionary, via Kaikki.org | [kaikki.org/dictionary](https://kaikki.org/dictionary/), [Wiktionary:Copyrights](https://en.wiktionary.org/wiki/Wiktionary:Copyrights) | CC BY-SA and GFDL (dual); the packs use CC BY-SA 4.0. Kaikki asks for a link to kaikki.org and a citation of Wiktextract in research | Yes |
| CC-CEDICT | [mdbg.net CC-CEDICT page](https://www.mdbg.net/chinese/dictionary?page=cc-cedict) | CC BY-SA 4.0: attribution and share-alike, commercial use allowed | Yes |
| Tatoeba | [tatoeba.org/downloads](https://tatoeba.org/en/downloads) | CC BY 2.0 FR; part of the sentences also CC0 1.0 | Yes |
| wordfreq | [README](https://github.com/rspeer/wordfreq) | Data CC BY-SA 4.0 (code Apache 2.0). SUBTLEX was licensed to wordfreq on the condition that derived works credit its authors; OpenSubtitles and Google Books Ngrams ask for attribution | Yes; the SUBTLEX, OpenSubtitles and Google Books credits were missing and are now added to every wordfreq credit |
| NGSL, NAWL, TSL, BSL | [newgeneralservicelist.com](https://www.newgeneralservicelist.com/) | Creative Commons, commercial use allowed (CC BY-SA 4.0 per list) | Yes |
| Deutsch im Blick deck | [ghrgriner/deutsch-im-blick LICENSE](https://github.com/ghrgriner/deutsch-im-blick/blob/main/LICENSE.txt) | Original CC BY 4.0 (COERLL); the deck CC BY-SA 4.0 | Yes |
| Wikimedia Commons recordings | Commons API per file (at build time) | Per file; only PD, CC0, CC BY, CC BY-SA kept | Yes |
| Noto Emoji | `2D/svg/LICENSE` at the pinned tag | Apache 2.0 (root `LICENSE` is the fonts' OFL) | Yes |
| Unicode CLDR, emoji-test.txt | [cldr-json LICENSE](https://github.com/unicode-org/cldr-json/blob/49.0.0/LICENSE) | Unicode License v3 | Yes |

## Distribution (ADR 0016)
The user decided on 2026-12-19 to distribute the dictionary packs share-alike under CC BY-SA 4.0 ([ADR 0016](adr/0016-share-alike-distribution.md)); no legal review was made. Audio and media packs are collections whose items keep their own licenses. The code of this repository is licensed separately under the Apache License 2.0 ([ADR 0017](adr/0017-code-license.md), `LICENSE`, `NOTICE`); that license does not cover the data.

## Obligations carried into the product
- Every record keeps `license_id` and `attribution_text` in `SOURCE_RECORD`. Every `MediaAsset` keeps license and attribution.
- Every pack lists its sources in `pack_source`; `LexiconSdk.dataSources()` returns them merged, and `package:lexicon_sdk/licenses.dart` holds the license texts that must ship in full (Apache 2.0 with the Noto notice, Unicode License v3).
- The Reference_Client shows source and license of the displayed record, and its credits screen (`CreditsScreen`) lists every source of the open packs.
- CC BY-SA is share-alike: the pack data is distributed under CC BY-SA 4.0 with the attribution of every source (ADR 0016).
- License gate: a source without a license id or attribution documentation is rejected and contributes no records (Requirements 4.13, 4.14).

## References
- [Wiktextract](https://github.com/tatuylonen/wiktextract)
- [Kaikki.org license note](https://kaikki.org/simplewiktionary/index.html)
