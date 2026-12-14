# Requirements Document: German

## Introduction

Step 4 of the plan the user approved on 2026-12-10: new languages, German first, then Chinese and
Korean. Steps 1 to 3 delivered packs (ADR 0009), vocabulary selection and pack format 4 (ADR 0010)
and the private user dictionary (ADR 0011).

This feature adds German as a third language:
- German entries from two Wiktionary editions (user decision 2026-12-12): the German entries of
  the English Wiktionary (English glosses) and the German Wiktionary (German definitions and
  translation tables, including Vietnamese);
- German example sentences from Tatoeba, with their English and Vietnamese translations;
- vocabulary selection for German (about 20,000 core and 100,000 Words in total);
- German text handling for lookup: compound splitting and separable verbs;
- translations shown in several languages at once (Vietnamese and English for a German word),
  including indirect translations through English when no direct one exists.

The user's answers of 2026-12-12: use both Wiktionary sources; use a curated learner list only if
a reputable one allows commercial use, otherwise frequency only; accept Tatoeba's German pairs;
support compound splitting; show indirect translations.

"Platform Requirement N" refers to `.kiro/specs/language-knowledge-platform/requirements.md`,
"Selection Requirement N" to `.kiro/specs/vocabulary-selection/requirements.md`.

Out of scope:
- Chinese and Korean (later features; the design must not block them).
- German speech recognition and pronunciation assessment beyond what the speech engine already
  offers per language.
- Publishing the release or the packs.

## Glossary

- **Gloss_Source**: The English Wiktionary's German entries, whose senses are English glosses.
- **Definition_Source**: The German Wiktionary's German entries, whose senses are German
  definitions with translation tables.
- **Compound**: A German word made of two or more Words ("Haustür" = "Haus" + "Tür"), possibly
  with a linking element ("Arbeit-s-zimmer").
- **Separable_Verb**: A verb whose particle separates in a clause ("anrufen": "Ich rufe dich an").
- **Direct_Translation**: A translation stored with the source Lexeme or WordSense.
- **Indirect_Translation**: A translation reached through a Pivot_Language: the German Word is a
  translation of an English sense, and that English sense has a translation into the target
  language.
- **Pivot_Language**: English.
- **Display_Languages**: The ordered target languages an app shows translations in (for example
  Vietnamese, then English).

## Requirements

### Requirement 1: German sources

**User Story:** As a learner of German, I want German entries with meanings I can read.

#### Acceptance Criteria

1. THE import SHALL read the Gloss_Source and the Definition_Source as two sources, each with its
   license (CC BY-SA 4.0) and attribution, under the existing license gate (Platform Requirement
   4.13).
2. Lexemes of the two sources with the same lemma, language and part of speech SHALL be merged into
   one Lexeme (as `mergeLexemes` does today); each sense keeps its own source record.
3. Translation tables of the Definition_Source SHALL be imported for every target language with an
   installed or planned pack (Vietnamese, English), sense-level where the source names the sense.
4. Form-of entries and inflected forms of both sources SHALL become forms of their lemma
   (Selection Requirement 4).
5. Tatoeba German sentences SHALL be imported with links to German Lexemes and with their English
   and Vietnamese translations (PM-1 rules).

### Requirement 2: Vocabulary selection

**User Story:** As a learner, I want the German core to hold the words I meet first.

#### Acceptance Criteria

1. German SHALL be selected with wordfreq Zipf values and Tatoeba counts, within 20,000 core and
   100,000 Words in total.
2. A curated German list SHALL be used only if its license allows commercial use and its origin is
   documented; otherwise selection uses frequency only.
3. The selection report SHALL show the core tail and Coverage as for English and Vietnamese.

### Requirement 3: German text handling

**User Story:** As a learner reading German, I want to tap any word, including long compounds and
split verbs, and find its entry.

#### Acceptance Criteria

1. A German tokenizer SHALL be registered for German packs: words, multiword headwords, and
   German case rules (nouns capitalized) for lookup.
2. WHEN a tapped word has no entry and can be split into two or more known Words, possibly with a
   linking element, THEN lookup SHALL return the parts as candidates in order, marked as compound
   parts, with the full word shown.
3. WHEN a tapped word is the particle or stem of a Separable_Verb in the same clause, lookup
   SHALL return the separable verb ("rufe … an" → "anrufen") before the stem's own entry.
4. Search SHALL find a compound by its parts only through lookup, not change existing search
   ranking.
5. Compound splitting SHALL be deterministic and SHALL never split a word that has its own entry.

### Requirement 4: Translations in several languages

**User Story:** As a Vietnamese learner of German, I want to see the Vietnamese and the English
translation of a German word together.

#### Acceptance Criteria

1. THE SDK SHALL return translations of a sense or lexeme for every language, and SHALL let an app
   ask for them in its Display_Languages order.
2. WHEN a German sense has no Direct_Translation into a Display_Language, THE SDK SHALL return its
   Indirect_Translations through English, when the English pack is installed.
3. An Indirect_Translation SHALL be marked as indirect, name the English sense it went through, and
   carry the attribution of both records.
4. Indirect_Translations SHALL be computed at read time from installed packs and SHALL NOT be
   stored in packs.
5. The Reference_Client SHALL show translations grouped by language and mark indirect ones.

### Requirement 5: Packs and size

#### Acceptance Criteria

1. German SHALL be split into `de-core` and `de-ext` packs, format 4, lossless against the
   selected release.
2. THE trial SHALL report sizes, gzip sizes, lookup latency and Coverage for German, and SHALL
   confirm that the dictionary records of the English and Vietnamese packs (lexemes, forms,
   senses, translations, pronunciations) lose no row and gain only rows that involve German;
   example sentences may be chosen again by the linker's ranking. (Revised with the user's
   approval, 2026-12-14: indirect translations need the English translations into German in the
   English packs.)

### Requirement 6: Quality and documentation

#### Acceptance Criteria

1. Property tests SHALL cover compound splitting, separable verbs and indirect translations, with
   at least 100 runs.
2. German lookup SHALL meet the latency budget of Platform Requirement 6.12.
3. The SDK API SHALL change only by additions. An ADR and the pipeline, sources, architecture and
   SDK docs SHALL describe the feature.
