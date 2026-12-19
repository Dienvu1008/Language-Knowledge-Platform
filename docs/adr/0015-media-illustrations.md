# ADR 0015: Illustrations (Media)

Status: Accepted (decisions M1 to M9 approved by the user, 2026-12-19; M4 revised after the sample the same day)

## Context
Step 5 of the plan: pictures next to dictionary entries, shown offline. The app is commercial, so every picture needs a license that allows commercial use and modification. Pack distribution is postponed, so pictures must not make the dictionary packs larger. PM-2 (ADR 0014) already stores per-file license and credit in `media_asset`.

Spec: `.kiro/specs/media/`.

## Options considered
- **Kind of picture:** emoji artwork matched by CLDR names; photos from Commons through Wikidata; pictograms (Mulberry).
- **Emoji set:** Noto Emoji, OpenMoji (CC BY-SA 4.0), Twemoji (CC BY 4.0), Fluent Emoji (MIT).
- **Animated emoji:** Noto Animated Emoji now; later, when a license is published.
- **Matching:** short name only; short name or any rare keyword; the head of the short name.
- **Delivery:** one media pack per language; one shared media pack.

## Decision
- **M1** Emoji artwork, matched to Words through the Unicode CLDR emoji names of each language.
- **M2** Noto Emoji SVGs (Apache 2.0) and Noto's flag images (public domain).
- **M3** No animated emoji: Noto Animated Emoji has no published license ([noto-emoji#553](https://github.com/googlefonts/noto-emoji/issues/553)). The pack format accepts other media types (`video/lottie+json`) for later.
- **M4** A picture goes to a noun whose lemma equals the emoji's short name (ignoring case); in German also to a noun named by a rare keyword that ends the short name (Luftballon → Ballon); a country flag goes to the proper name of the country (case-sensitive). Of several Lexemes with the same lemma and part of speech, the one with the most senses. Not emoji (§ ′ ×), skin-tone and hair variants, keycaps and components are left out. At most 3 pictures per Lexeme.
- **M5** One optional pack per language, `<lang>-media` (tier `media`), depending on `<lang>-core`.
- **M6** Pack format 7: `media_asset` (one row per artwork, `noto-emoji:<code points>`), `media_data(media_asset_id, data)`, `illustration(lexeme_id, media_asset_id, rank)`. SVGs are minified.
- **M7** `SdkKnowledge.getIllustrations(lexemeId)` returns `Illustration` values with bytes, media type and credit; the SDK draws nothing.
- **M8** The Reference_Client draws the first SVG with `flutter_svg` (MIT), shows its credit, and lists the Noto and CLDR licenses on Flutter's license page.
- **M9** `tool/build_media_packs.dart` reads pinned local copies of CLDR 49.0.0, `emoji-test.txt` 18.0 and Noto `v2026-09-24-unicode18_0`; no network access.

Implementation choices made within the approved design:
- `media_link` of the dictionary packs is not used, so dictionary packs do not change; `Lexeme.media` stays as it was.
- A pack's `rank` is the order of a Lexeme's pictures; the rule that made the first one is in `media_report.json`.
- The build fails if more than 1% of the artwork a language needs is not a readable SVG.

## Consequences
- Coverage is small: in the sample of 2026-12-19, about 1.4 to 2.5% of core Lexemes (400 to 600 per language), almost all concrete nouns (animals, food, objects, vehicles, places, flags).
- A media pack is about 5 to 6.5 MB.
- The Noto repository's root `LICENSE` is the fonts' SIL OFL since 2024-07-29, while its README calls the images Apache 2.0; the artwork folder's own `LICENSE` is Apache 2.0, which the build relies on. The app ships the Apache text with a notice that the SVGs were minified.
- Photos (Commons through Wikidata) and pictograms can be added later as further media sources in the same pack format.
