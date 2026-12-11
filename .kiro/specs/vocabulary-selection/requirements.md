# Requirements Document: Vocabulary selection and size reduction

## Introduction

Step 2 of the plan the user approved on 2026-12-10. Step 1 (language packs, ADR 0009) splits a full
release into packs, but the 2026.12.10 trial gave `en-full` at 3.56 GB (1.26 GB gzip) with
1,502,913 English lexemes. The user wants about 100,000 words per language at most, in a core tier
(about 20,000) and an extended tier.

This feature:
- chooses which words each language ships, and in which tier, from frequency data and curated word
  lists with commercial-friendly licenses;
- writes that choice as the Tier_Assignment the splitter already reads;
- lets the splitter leave out words that are in no tier;
- turns Wiktionary "form of" entries (such as "ran" or "houses") into forms of their lemma, so they
  stop counting as words and inflected text can be looked up;
- removes data that costs space and carries nothing (source records no row references);
- measures what is left and reports sizes and coverage.

The release used is 2026.12.10 or a rebuild of it (internal, not published). "Platform Requirement
N" refers to `.kiro/specs/language-knowledge-platform/requirements.md`, "Pack Requirement N" to
`.kiro/specs/language-packs/requirements.md`.

Out of scope:
- New languages (step 4). The design must work for them without code changes where frequency data
  exists.
- The private user dictionary (step 3) and media (step 5).
- Publishing a release or packs.

## Glossary

- **Word**: A distinct lemma of a language, as written (`run` and `Run` are two words; the noun
  and verb `run` are one word with two lexemes). The 100,000 cap counts words.
- **Frequency_Source**: A table of word frequencies for one language, with its license.
- **Curated_List**: A word list meant for teaching (for example NGSL), with its license. Words on it
  are placed in the core tier.
- **Selection_Config**: The JSON input of the selector: sources, lists, rules and tier sizes per
  language.
- **Score**: The number the selector ranks words by.
- **Coverage**: The share of word tokens in a test corpus that belong to a selected word or one of
  its forms.
- **Form-of entry**: A Wiktionary entry whose every sense only points to another lemma (tags
  `form-of` or `alt-of`, field `form_of` or `alt_of`).

## Requirements

### Requirement 1: Licenses

**User Story:** As the product owner of a commercial app, I want every input to allow commercial
use.

#### Acceptance Criteria

1. THE selector SHALL accept a Frequency_Source or Curated_List only with a declared license
   identifier and attribution text, and SHALL reject identifiers outside an allow-list (CC0,
   CC BY, CC BY-SA, MIT, Apache-2.0 and the like). Licenses with NC or ND terms SHALL be rejected.
2. THE selection report and the pack catalog SHALL list each source used and its license, so the
   app can credit them. Frequency numbers are not stored in packs.
3. `docs/data-sources-and-licensing.md` SHALL describe each new source, its license and how the
   derived Tier_Assignment is licensed.

### Requirement 2: Scoring and tiers

**User Story:** As a learner, I want the core tier to hold the words I meet most, and the extended
tier the next most useful ones.

#### Acceptance Criteria

1. FOR each language, THE selector SHALL compute a Score per Word from the configured
   Frequency_Sources and rules, and SHALL rank Words by Score, with ties broken by the Word in code
   point order.
2. Words on a configured Curated_List SHALL be in the core tier, ahead of every other Word.
3. THE core tier SHALL hold at most `coreSize` Words and the core and extended tiers together at
   most `maxWords` Words (defaults 20,000 and 100,000). Every lexeme of a selected Word SHALL get
   the Word's tier.
4. Form-of entries SHALL not count as Words and SHALL not be selected (Requirement 4 keeps their
   text as forms).
5. THE configurable rules SHALL at least allow:
   - lowering the Score of Words whose every sense carries a configured tag (default: obsolete,
     archaic, rare, dated, misspelling);
   - lowering the Score of proper nouns and of capitalized Words that also exist in lowercase;
   - scoring a multiword Word from its component words and from corpus counts.
6. FOR a language without a usable Frequency_Source for some Words (Vietnamese multi-syllable words
   are not in wordfreq), THE selector SHALL fall back to the configured secondary signals and
   report how many Words were scored by each signal.
7. THE selector SHALL be deterministic: the same release, config and sources SHALL give a
   byte-identical Tier_Assignment and report.

### Requirement 3: Leaving words out of the packs

**User Story:** As an app developer, I want packs to contain only the selected words.

#### Acceptance Criteria

1. THE Tier_Assignment SHALL allow the tier `none`, and the splitter SHALL accept `none` as the
   default tier. Lexemes in `none` SHALL be in no pack.
2. Rows owned by an excluded lexeme (senses, forms, pronunciations, translations, examples,
   relations, links) SHALL be in no pack. A corpus sentence linked only to excluded lexemes SHALL
   be in no pack.
3. References to excluded records SHALL behave as Soft_References (Pack Requirement 4.4): they are
   left out without an error.
4. THE split SHALL stay lossless relative to the selection: for every table, the union of the
   packs SHALL equal the rows of the release owned by selected lexemes (shared rows deduplicated),
   and Hard_References SHALL resolve as before.
5. THE full release SHALL stay unchanged and SHALL remain the source for later selections.

### Requirement 4: Forms instead of form-of entries

**User Story:** As a learner, I want to tap "ran" and get "run", without "ran" taking a place in my
word list.

#### Acceptance Criteria

1. THE Kaikki adapter SHALL import a form-of entry as `lexeme_form` rows of the target lemma's
   lexemes in the same language, with the form kind mapped from the Wiktionary tags
   (plural, inflection, comparative, superlative, alternative spelling).
2. THE Kaikki adapter SHALL also import the `forms` list of an entry (its inflection table) as
   `lexeme_form` rows.
3. A form-of entry whose target lemma is not in the release SHALL stay an ordinary lexeme.
4. A form-of entry that also has a sense of its own (not only "form of") SHALL stay a lexeme and
   SHALL also add its forms.
5. `findByForm` and the lookup engine SHALL resolve imported forms to their lemma's lexemes, and
   the example linker SHALL link corpus sentences through forms (an exact form match counts as a
   match of the lemma).
6. Forms SHALL be deduplicated per lexeme and form text, and SHALL not include the lemma itself.

### Requirement 5: Size reduction

**User Story:** As a learner on a phone, I want packs as small as they can be without losing what I
see.

#### Acceptance Criteria

1. THE publish stage SHALL not write source records that no row references (179,690 in
   2026.12.10).
2. THE feature SHALL measure the size of each table and index in the full release and in each
   pack, with a tool that runs on the 4 GB release.
3. IF after selection the source records take more than a quarter of an English pack, THEN the
   feature SHALL store the attribution text that repeats across records once per source and
   language, keeping `SourceRecord` and the SDK API unchanged (format 4). Otherwise this item is
   recorded as not needed.
4. Every change SHALL keep provenance complete: each displayed record SHALL still resolve to its
   source name, license and attribution (Platform Requirement 2).

### Requirement 6: Search over several packs

**User Story:** As a learner, I want lookups in Vietnamese as fast over packs as over one file.

#### Acceptance Criteria

1. WHEN a search names a source language, THE Pack_Set search SHALL query only the packs of that
   language. Results SHALL be the same as querying every pack.
2. THE 2026.12.10 spot check SHALL show Vietnamese searches over the packs no slower than 1.2 times
   the single file.

### Requirement 7: Verification, report and trial

**User Story:** As the product owner, I want numbers that show the selection is sensible and the
packs are small.

#### Acceptance Criteria

1. THE selector SHALL write a report per language: Words per tier, lexemes per tier, Words scored
   by each signal, the 50 first and last Words of each tier, and Coverage of the core tier and of
   both tiers on a test corpus (Tatoeba sentences of that language).
2. THE test suite SHALL include property tests with at least 100 runs for:
   - tier sizes and Curated_List placement;
   - determinism of the selector;
   - lossless split relative to the selection;
   - forms resolving to their lemma.
3. A trial SHALL rebuild the release with forms, select English and Vietnamese, split into
   `en-core`, `en-ext`, `vi-core` and `vi-ext`, and record sizes, gzip sizes, counts, Coverage and
   durations in `docs/implementation-status.md` with a CI run link.
4. An ADR and updates to `docs/data-import-pipeline.md`, `docs/data-sources-and-licensing.md` and
   `docs/data-architecture.md` SHALL describe the selection.
