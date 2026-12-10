# Requirements Document: PM-1 Tatoeba example sentences

## Introduction

This feature adds example sentences from Tatoeba (https://tatoeba.org) to the
English-Vietnamese Dataset_Release. It implements post-MVP task PM-1 in
`docs/planning/post-mvp.md`, with the decisions T1 to T6 that the user approved on 2026-12-10:

- **T1:** Sentences are linked to lexemes by a new link step at publish time, after every
  source is staged. It uses longest-match tokens against the lemma set, and caps the number of
  sentences per lexeme.
- **T2:** A new many-to-many table `example_link` connects sentences and lexemes.
- **T3:** A new table `example_translation` pairs a sentence with its translation.
- **T4:** Each record can carry its own license and attribution, which override the source's.
- **T5:** Only English and Vietnamese sentences that are translations of each other are imported.
- **T6:** The SDK exposes examples of a lexeme with their translations and attribution, and the
  Reference_Client shows them.

The pipeline's stage order (Platform Requirement 4.1, 20.4) does not change. This feature adds
two tables to the Knowledge_Database (format version 1 to 2), extends the `RawRecord` contract,
and adds a step to the publisher. Each change is listed in the design.

"Platform Requirement N" refers to `.kiro/specs/language-knowledge-platform/requirements.md`.

Out of scope:
- Tatoeba audio, which has its own per-file licenses and is covered by PM-2.
- Sentence tags.
- Languages other than English and Vietnamese.
- Linking sentences to senses (word_sense) rather than lexemes.
- Inflected-form matching. The release has no lexeme forms yet.
- Full-text search over sentences.

## Glossary

- **Tatoeba_Sentence**: A sentence in a Tatoeba export, identified by its Tatoeba sentence id.
- **Sentence_Pair**: Two Tatoeba_Sentences joined by a Tatoeba link, one English and one
  Vietnamese.
- **Corpus_Sentence**: A pipeline record for a sentence that has no lexeme reference yet.
- **Example_Link**: A row connecting one example sentence to one lexeme.
- **Link_Step**: The publish-time step that tokenizes Corpus_Sentences and creates Example_Links.
- **Sentence_Cap**: The maximum number of Example_Links a lexeme receives from one source.
- **Record_License_Override**: A license id and attribution text carried by a single record.
  It replaces the source-level values in that record's Provenance_Record.

## Requirements

### Requirement 1: Tatoeba adapter

**User Story:** As a data maintainer, I want an import adapter for the Tatoeba exports, so that
English-Vietnamese sentence pairs can be built into a release.

#### Acceptance Criteria

1. THE Import_Pipeline SHALL provide a `TatoebaAdapter` that implements `ImportAdapter`. It is
   registered as `tatoeba` in `bin/import.dart`.
2. THE adapter SHALL read these tab-separated exports:
   - `eng_sentences_detailed.tsv` and `vie_sentences_detailed.tsv`, with the fields id, lang,
     text, username, date added and date modified.
   - `eng-vie_links.tsv`, with the fields id and translation id.
   - optionally `eng_sentences_CC0.tsv`, with the fields id, lang, text and date modified.
3. THE adapter SHALL emit only sentences that belong to at least one English-Vietnamese
   Sentence_Pair.
4. THE adapter SHALL map the language codes `eng` to `en` and `vie` to `vi`. It SHALL emit each
   sentence once, even when it belongs to several pairs.
5. THE adapter SHALL emit one translation record per direction of each Sentence_Pair.
6. THE adapter SHALL apply NFC normalization through the existing Normalize stage, and SHALL
   skip sentences whose text is empty after trimming.
7. THE adapter's output SHALL be deterministic. The same files in any line order SHALL give the
   same records, in ascending order of Tatoeba id.

### Requirement 2: Per-sentence license and attribution (T4)

**User Story:** As a data maintainer, I want every sentence to carry its own contributor and
license, so that the release meets Tatoeba's attribution terms.

#### Acceptance Criteria

1. THE `RawRecord` SHALL accept an optional Record_License_Override (license id and attribution
   text). The `attachProvenance` step SHALL use it for that record instead of the source-level
   values.
2. THE license gate SHALL still require a source-level license id and attribution text. A source
   without them SHALL be rejected with no records, as today (Platform Requirement 4.13, 4.14).
3. WHEN only one of the two override values is set, or either is blank, THE pipeline SHALL
   exclude the record and report it in the validation report.
4. THE adapter SHALL set the license id `CC0-1.0` for sentences listed in the CC0 export, and
   `CC-BY-2.0-FR` for all others.
5. THE attribution text of a CC BY sentence SHALL name the contributor's Tatoeba username, the
   sentence id and URL, and the license. WHEN the username is missing (`\N`), it SHALL credit
   "Tatoeba contributors".
6. THE override values SHALL be part of the record's content fingerprint, so that a change of
   contributor or license between releases is recorded in the update history (Platform
   Requirement 2.3).
7. Records from other adapters that carry no override SHALL keep exactly the current behavior.

### Requirement 3: Linking sentences to lexemes (T1, T2)

**User Story:** As a learner, I want example sentences shown under the words they contain, so
that I can see each word in use.

#### Acceptance Criteria

1. THE publisher SHALL run a Link_Step after all sources are staged and lexemes are merged. The
   step SHALL tokenize each Corpus_Sentence and create Example_Links to the final (merged)
   lexemes of the same language.
2. THE Link_Step SHALL use greedy longest-match over at most 6 tokens against the release's
   lemmas, so that "xe đạp" and "look up" link as one expression. Tokens consumed by a longer
   match SHALL not also link on their own.
3. THE Link_Step SHALL match a token sequence to lemmas with the same text first. Only when no
   exact lemma exists SHALL it match lemmas that differ in letter case.
4. WHEN a matched lemma has several lexemes (different parts of speech), THE Link_Step SHALL
   link the sentence to each of them.
5. THE Link_Step SHALL give each lexeme at most Sentence_Cap sentences per source (default 5,
   configurable in the build config). It SHALL choose them deterministically: sentences with 4
   to 20 tokens first, then fewer tokens, then lower Tatoeba id.
6. THE Link_Step SHALL drop every Corpus_Sentence that receives no Example_Link, together with
   its translation records. It SHALL report the number dropped in the release manifest.
7. THE Link_Step SHALL be independent of batch size and input order, so that the release stays
   byte-identical for the same inputs (Platform Requirement 4.9).
8. THE Knowledge_Database SHALL store Example_Links in a new table `example_link (example_id,
   lexeme_id)` with a primary key on both columns and foreign keys to `example_sentence` and
   `lexeme`.

### Requirement 4: Sentence translations (T3)

**User Story:** As a learner, I want an example sentence shown with its translation.

#### Acceptance Criteria

1. THE Knowledge_Database SHALL store sentence translations in a new table
   `example_translation (example_id, translation_example_id)`. Both columns SHALL reference
   `example_sentence`, so that a translation keeps its own text, language and attribution.
2. THE publisher SHALL keep a translation row only when both sentences are published.
3. THE domain model SHALL expose translations of an example as `ExampleSentence` values, with no
   change to the existing `ExampleSentence` fields.

### Requirement 5: Schema version and compatibility

**User Story:** As an app developer, I want the new SDK to read both the existing release and
the new one.

#### Acceptance Criteria

1. THE Knowledge_Database format SHALL become version 2. It adds `example_link`,
   `example_translation` and their indexes, and changes no existing table.
2. THE SQLite `user_version` (Drift `schemaVersion`) of release files SHALL stay 1, so that
   Drift opens both formats read-only without attempting a migration.
3. WHEN the SDK opens a format 1 release (2026.12.08), THE new example and translation reads
   SHALL return the format 1 results (sense- and lexeme-level examples, no translations), with
   no error. The SDK SHALL detect the new tables by name, not by version number.
4. THE SDK of the MVP SHALL still open a format 2 release and ignore the new tables.
5. THE release manifest SHALL record `formatVersion: 2` next to the existing `schemaVersion`,
   and per-table counts for the new tables.
6. THE release integrity checks SHALL also verify that every `example_link` and
   `example_translation` row refers to existing rows. They SHALL also verify that every
   example sentence has a sense, a lexeme or at least one Example_Link.

### Requirement 6: SDK and Reference_Client (T6)

**User Story:** As a learner using an app, I want to see each word's Tatoeba sentences with
their translation and credit.

#### Acceptance Criteria

1. THE `ExampleRepository` SHALL return linked sentences from `getByLexeme`, in addition to the
   examples whose `lexeme_id` matches. It SHALL also offer `getTranslations(exampleId)`.
2. THE SDK SHALL expose `getExamplesOfLexeme(lexemeId)` and `getTranslationsOfExample(exampleId)`
   with `Result` values, as its other knowledge reads do.
3. THE ordering of lexeme examples SHALL be deterministic: sense-linked examples in their
   existing order, then linked sentences in Link_Step selection order.
4. THE SDK's per-record attribution (`attributionForSourceRecord`) SHALL return the sentence's
   own contributor and license.
5. THE Reference_Client lexeme detail screen SHALL show an "Examples" section with the linked
   sentences. Each sentence SHALL show its translations and its attribution line, and the
   sentence text SHALL stay tappable for lookup.

### Requirement 7: Documentation, verification and release

**User Story:** As a maintainer, I want the change documented, tested and built into a release.

#### Acceptance Criteria

1. THE test suite SHALL include:
   - a fixture import with a small set of Tatoeba files, which checks the records, licenses,
     attribution and translations;
   - a license-gate test for a Tatoeba source without license documentation;
   - property tests for Link_Step determinism, the Sentence_Cap, longest-match and the
     override rule (at least 100 iterations each);
   - repository and SDK tests on version 1 and version 2 databases.
2. `docs/data-sources-and-licensing.md`, `docs/data-import-pipeline.md`,
   `docs/database-schema.md` and `docs/planning/post-mvp.md` SHALL describe the changes, and an
   ADR SHALL record decisions T1 to T6.
3. A Dataset_Release SHALL be built with the Kaikki sources and Tatoeba. Its notes SHALL give
   per-entity counts, the Tatoeba export date, and the number of linked and dropped sentences.
4. THE release SHALL be published (GitHub release) only after the user approves its notes.
5. `docs/implementation-status.md` SHALL record PM-1 with test evidence and a CI run link.
