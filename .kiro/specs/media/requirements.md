# Requirements Document: Media (illustrations)

## Introduction

Step 5 of the plan (`docs/planning/future.md` FU-2): pictures attached to Words, shown offline next to the entry. The first version uses emoji artwork in SVG, matched to Words through the Unicode CLDR emoji names of each language. Animated emoji (Lottie) are prepared for in the pack format but not shipped until their license is confirmed (design M3). The feature reuses the per-asset license handling of PM-2 (`media_asset`, ADR 0014).

Decisions M1 to M9 in `design.md` were approved by the user on 2026-12-19.

"Platform Requirement N" refers to `.kiro/specs/language-knowledge-platform/requirements.md`, "Packs Requirement N" to `.kiro/specs/language-packs/requirements.md`.

Out of scope:
- Photos from Wikimedia Commons or Wikidata (design M1, option (b); a later feature).
- Pictogram sets (Mulberry; design M1, option (c)).
- Video, user-uploaded images, image search.
- Hosting or downloading packs from a server (pack distribution is postponed by the user).
- Korean (paused by the user).

## Glossary

- **Emoji_Set**: A collection of emoji artwork with one license, for example Noto Emoji or OpenMoji.
- **Annotation**: The CLDR short name (`tts`) and keywords of an emoji in one language, for example 🐕 "dog" in English, "chó" in Vietnamese.
- **Illustration**: One picture stored in a Media_Pack, with its Lexeme, rank, media type and Credit.
- **Media_Pack**: A pack file `<lang>-media` holding the Illustrations of one language's core Words.
- **Credit**: The author and license text an Illustration must show or list.

## Requirements

### Requirement 1: Sources and licenses

**User Story:** As the app owner, I want every picture to carry a license that allows a commercial app, so that the app can ship it.

#### Acceptance Criteria

1. THE media build SHALL use only artwork whose license allows commercial use and modification (no NC or ND terms), and SHALL record the license identifier, Credit and source URL of every Illustration (Platform Requirement 15.4).
2. THE media build SHALL read Annotations from a pinned CLDR release and artwork from a pinned Emoji_Set release, both recorded in the build report.
3. THE platform SHALL list every Emoji_Set and CLDR license in `docs/data-sources-and-licensing.md`, and the Reference_Client SHALL show them on a licenses screen.

### Requirement 2: Matching pictures to Words

**User Story:** As a learner, I want a picture only when it shows the Word I am reading.

#### Acceptance Criteria

1. THE media build SHALL link an emoji to a core Lexeme of a language WHEN the emoji's Annotation in that language matches the Lexeme's lemma under the rule of design M4.
2. THE media build SHALL skip emoji the rule excludes (skin-tone variants, components, keycaps, and others listed in the design) and count the skipped ones in the build report.
3. THE media build SHALL keep at most 3 Illustrations per Lexeme, ordered by rank.
4. THE build report SHALL list, per language, the number of matched Lexemes and a random sample of 100 matches for a person to review.

### Requirement 3: Media packs

**User Story:** As a learner, I want to install pictures for a language only if I want them.

#### Acceptance Criteria

1. THE media build SHALL write one Media_Pack per language for the core Words of the selection.
2. A Media_Pack SHALL depend on the core pack of its language and SHALL be opened, verified and listed by the Pack_Set like any pack (Packs Requirement 5).
3. THE dictionary packs and Audio_Packs SHALL keep every row of release 2026.12.18.
4. A Pack_Set without a Media_Pack SHALL behave as before (Platform Requirement 15.5).

### Requirement 4: SDK and client

**User Story:** As an app developer, I want the pictures of a Word with their bytes and credit, so that I can draw them with any renderer.

#### Acceptance Criteria

1. THE SDK SHALL return the Illustrations of a Lexeme with their bytes, media type and Credit.
2. THE SDK SHALL not depend on an image, SVG, Lottie or Flutter package.
3. THE Reference_Client SHALL draw the first Illustration of an entry and show its Credit.

### Requirement 5: Tests, trial and documentation

1. Property tests of the design SHALL run at least 100 times each.
2. A trial SHALL build the four Media_Packs and report matched Lexemes, Illustration counts, sizes, gzip sizes and read latency per language.
3. An ADR, the sources and licensing document, the SDK documentation and the CHANGELOG SHALL describe the feature; SDK changes SHALL be additive.
