# Design Document: Media (illustrations)

Status: approved. M1 to M9 approved by the user on 2026-12-19 (the proposed option of each).

Pinned inputs: CLDR JSON 49.0.0 (`cldr-49.0.0-json-full.zip`), Noto Emoji `v2026-09-24-unicode18_0`, Unicode `emoji-test.txt` of the same Unicode version.

## Overview

The build reads the CLDR emoji Annotations of en, vi, de and zh, matches them to the core Lexemes of release 2026.12.18, and writes one optional `<lang>-media` pack per language holding the SVG artwork of the matched emoji with its license and credit. The SDK returns a Lexeme's Illustrations as bytes; the Reference_Client draws them with `flutter_svg`. The design follows PM-2 (ADR 0014): a separate pack tier, a dedicated table, an additive SDK call, and nothing in the dictionary packs changes.

Existing schema: `media_asset(id, media_type, license_id, attribution_text, source_reference)` and `media_link(entity_stable_id, media_asset_id)` are reserved in every Knowledge_Database (Platform Requirement 15); `Lexeme.media` and `WordSense.media` read `media_link` of the pack that holds the Lexeme. Audio packs (format 6) already fill `media_asset`.

## Decisions

### M1 Kind of picture
- **(a) Emoji artwork matched through CLDR Annotations (proposed).** About 1,900 emoji without skin-tone variants, one consistent style, small SVG files, curated names in all four languages. Covers concrete nouns (animals, food, objects, vehicles, weather, flags of countries) and some feelings and activities; most core Words will have no picture.
- (b) Photos from Wikimedia Commons through Wikidata (`P18` of the sense's item). More nouns, but the import does not keep Wikidata ids yet, photos vary in quality and content, each file has its own license, and a JPEG thumbnail is usually several times larger than an emoji SVG.
- (c) Pictograms (Mulberry Symbols, about 3,400 SVG, CC BY-SA 4.0, English names only). Vietnamese, German and Chinese would need matching through translations. Mulberry asks that the symbols themselves are not sold, which needs checking for a paid app.

ARASAAC and Sclera are excluded (non-commercial licenses).

### M2 Emoji_Set
- **(a) Noto Emoji (proposed).** SVG artwork under Apache 2.0, flag images public domain ([googlefonts/noto-emoji](https://github.com/googlefonts/noto-emoji)). No share-alike; Apache 2.0 asks for the license text and notices in the app, not a credit on each picture. Same style as the Android keyboard and as the animated Noto set (M3).
  - Checked while building (2026-12-19): since commit `254596e` (2024-07-29) the repository's root `LICENSE` is the SIL OFL 1.1 of the fonts, while the README still says images are Apache 2.0. At the pinned tag `2D/svg/LICENSE` is the Apache 2.0 notice of the artwork itself, so the SVGs are Apache 2.0. The app ships the full Apache 2.0 text with that notice, and because the build minifies the files it states so (section 4(b)) in the license text and in each credit ("(minified)").
- (b) OpenMoji, CC BY-SA 4.0 ([hfg-gmuend/openmoji](https://github.com/hfg-gmuend/openmoji)): credit required, modified artwork must stay CC BY-SA.
- (c) Twemoji, graphics CC BY 4.0 ([jdecked/twemoji](https://github.com/jdecked/twemoji)): credit required; the project accepts it in the About screen.
- (d) Microsoft Fluent Emoji, MIT ([microsoft/fluentui-emoji](https://github.com/microsoft/fluentui-emoji)): flat and color SVG; the color SVGs use many gradients.

### M3 Animated emoji (Lottie)
The only redistributable animated set found is Noto Animated Emoji (about 880 Lottie files of 36 to 66 KB). Third-party projects state CC BY 4.0, but Google's site and repository name no license, and [noto-emoji issue #553](https://github.com/googlefonts/noto-emoji/issues/553) asking for it is unanswered.
- **(a) Not shipped now (proposed).** The pack format accepts the media type `video/lottie+json`, so the set can be added when Google states a license.
- (b) Ship under CC BY 4.0 on the strength of third-party statements. Not recommended for a commercial app.

### M4 Matching rule
As revised after the sample of task 1 (approved by the user on 2026-12-19). Per language, from that language's CLDR Annotations (`annotations` and `annotationsDerived` of the pinned release):
1. **name** (rank 0): the emoji's short name (`tts`) equals the lemma of a noun, ignoring case;
2. **head** (rank 1, German only): a keyword carried by at most 2 emoji equals the lemma of a noun and ends the short name (compounds: "Luftballon" → Ballon, "Zahnbürste" → Bürste), with at least 3 letters;
3. **flag** (rank 2): for a country flag (emoji-test subgroup `country-flag`), the text after "flag:" in the short name equals the lemma of a proper name, case-sensitive ("Germany", "Đức"; not "china" the porcelain).

Only nouns and, for flags, proper names are linked; the sample showed that other parts of speech are mostly verbs or adjectives spelled like the noun ("onion" verb, "Hammer" adjective). When several Lexemes of the same part of speech share a lemma, only the one with the most senses gets the picture (homographs such as "desert" "what one deserves"; ties go to the smaller Stable_Identifier). Excluded: characters that are not emoji (not in `emoji-test.txt`, such as ′ / § ×), skin-tone and hair variants, keycaps, and the group "Component". At most 3 Illustrations per Lexeme (rank, then code points).

Rejected after the sample: matching any keyword (about half wrong: "hard" → 🦻, "wild" → 🥦); the head rule in English, Vietnamese and Chinese (about a third wrong: "no entry" → entry, "lao đi" → lao).

### M5 Delivery
- **(a) One optional pack per language, `<lang>-media`, tier `media`, depending on `<lang>-core` (proposed).** Matches the audio packs; an emoji used by several languages is stored once in each pack, which costs little at SVG sizes.
- (b) One shared `media` pack for all languages. Smaller in total, but the pack model gives every pack one language, and removing a language would not remove its pictures.

### M6 Pack format 7
`KnowledgeDatabase.mediaPackFormatVersion = 7`. Tables: `language`, `pack_info`, `media_asset` (one row per artwork, id `noto-emoji:<code points>`, media type `image/svg+xml`), `media_data(media_asset_id PRIMARY KEY, data BLOB)`, and `illustration(lexeme_id, media_asset_id, rank, PRIMARY KEY (lexeme_id, media_asset_id))` with an index on `lexeme_id`. Artwork is stored once per pack and linked to many Lexemes. SVG files are minified (comments, metadata and editor attributes removed) without changing the drawing. Dictionary packs stay at format 5, audio packs at 6.

`media_link` of the dictionary packs is not used: it belongs to the pack holding the Lexeme, which would mean changing dictionary packs.

### M7 SDK
- `Illustration` in `lexicon_core`: `mediaAssetId`, `lexemeId`, `mediaType`, `bytes`, `rank`, `licenseId`, `credit`, `sourceReference`.
- `KnowledgePackSet.illustrations(lexemeId)` and `hasMedia(language)`; `SdkKnowledge.getIllustrations(lexemeId)` returning `Result<List<Illustration>>`, empty without a Media_Pack.
- No renderer in the SDK; the app draws the bytes.

### M8 Reference_Client
`flutter_svg` (MIT) draws the first Illustration on the entry screen, 96 logical pixels, with its Credit below in small text; the `PACKS` define opens media packs like audio packs. A licenses entry through Flutter's `LicenseRegistry` adds the Apache 2.0 text of Noto Emoji and the Unicode License of CLDR. The dependency policy test allows `flutter_svg` in the Reference_Client only.

### M9 Build
`import_pipeline/tool/build_media_packs.dart`, reading a pinned CLDR JSON release (`cldr-annotations-full`, `cldr-annotations-derived-full`) and a pinned Noto Emoji tag from local folders the user downloads; no network access during the build. Writes `media_report.json` (matches per rule, skipped emoji per reason, sizes, the 100-match review sample) and adds the packs to `catalog.json`. Expected to take minutes, not hours.

## Correctness properties

- **ME1 Matching**: for random annotation tables and lemma lists, every link satisfies rule 1 or 2 of M4, no Lexeme has more than 3, ranks are 0 or 1, and excluded emoji never appear.
- **ME2 Pack round trip**: for random Illustrations, writing a Media_Pack and reading it back through the Pack_Set returns the same bytes, media types, credits and order; every `media_asset` row has a non-empty license, credit and source.
- **ME3 No effect without the pack**: for random Pack_Sets, adding or removing a Media_Pack changes no result of search, lookup, `getAudioClips` or `Lexeme.media`.
- **ME4 Dictionary packs unchanged**: `compare_packs` of the eight dictionary packs and four audio packs against 2026.12.18 removes and adds no row (trial).

## Error handling

- An emoji whose SVG is missing in the Emoji_Set is skipped and counted.
- An SVG that fails to parse as XML is skipped and counted; the build fails if more than 1% fail.
- A Media_Pack with an unknown media type opens; the SDK returns the Illustration and the app decides whether it can draw it.

## Testing

Unit tests for annotation parsing, exclusions and SVG minifying; ME1 to ME3 with glados (at least 100 runs); a widget test drawing an SVG Illustration with its Credit; the trial for ME4.
