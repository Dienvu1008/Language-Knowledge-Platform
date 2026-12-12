# Requirements Document: Private user dictionary

## Introduction

Step 3 of the plan the user approved on 2026-12-10 (language packs, ADR 0009; vocabulary
selection, ADR 0010). The packs hold at most 100,000 words per language, chosen by frequency. A
learner will meet words that are not in any pack (slang, names, technical terms, words of a course
book), and will want their own meaning or translation for words that are.

This feature lets the user:
- add their own entries: a headword with senses, translations and example sentences;
- add their own senses, translations and examples to an entry of an installed pack;
- edit and delete what they added;
- find their entries through search and tap-to-look-up, next to the dataset entries;
- save their senses as vocabulary and study them with flashcards, like dataset senses.

User content stays on the device, in the User_Database. It is never written into a pack, never
replaced by a Dataset_Release or pack update, and never sent anywhere.

"Platform Requirement N" refers to `.kiro/specs/language-knowledge-platform/requirements.md`,
"Pack Requirement N" to `.kiro/specs/language-packs/requirements.md`.

Out of scope:
- Editing or hiding dataset content. A user sense is added next to the dataset senses; it does
  not replace them.
- Forms, pronunciations, audio, images and word relations of user entries.
- Sync between devices and sharing entries with other users. Records carry `last_modified` so
  sync can be added later (Platform Requirement 20.6).
- Import and export of a user dictionary as a file. The User_Database backup already contains it.
- AI-generated entries. An AI suggestion the user accepts would be a later feature with its own
  provenance rules (Platform Requirement 14).

## Glossary

- **User_Entry**: A headword created by the user: lemma, language and part of speech, with zero or
  more User_Senses. It behaves as a Lexeme.
- **User_Sense**: A meaning written by the user: definition text and its language. It belongs to a
  User_Entry or to a dataset Lexeme. It behaves as a WordSense.
- **User_Translation**: A translation written by the user, for a User_Sense or for a dataset
  WordSense.
- **User_Example**: An example sentence written by the user, for a User_Sense.
- **User_Content**: User_Entries, User_Senses, User_Translations and User_Examples.
- **Host_Lexeme**: The dataset Lexeme a User_Sense is attached to.
- **Layered_Repositories**: The `lexicon_core` repositories that return pack records and
  User_Content together.

## Requirements

### Requirement 1: Create, edit and delete

**User Story:** As a learner, I want to add a word that the dictionary does not have, with my own
meaning and translation.

#### Acceptance Criteria

1. THE SDK SHALL create a User_Entry from a lemma, a language and a part of speech, and return it
   as a `Lexeme`. The same lemma, language and part of speech MAY exist in a pack and as a
   User_Entry.
2. THE SDK SHALL add, edit, reorder and delete User_Senses of a User_Entry, and add, edit and
   delete User_Translations and User_Examples of a User_Sense.
3. THE SDK SHALL add a User_Sense to a dataset Lexeme of an installed pack, and a User_Translation
   to a dataset WordSense.
4. WHEN a value is empty, too long, or has a language code that does not parse, THE SDK SHALL
   return a `ValidationError` naming the field and store nothing.
5. WHEN a User_Entry is deleted, THE SDK SHALL delete its User_Senses, User_Translations and
   User_Examples in one transaction.
6. THE SDK SHALL NOT change, hide or delete dataset records.

### Requirement 2: Identity and provenance

**User Story:** As a learner, I want to see which meanings I wrote and which come from the
dictionary.

#### Acceptance Criteria

1. Every User_Content record SHALL have a Stable_Identifier that cannot equal the identifier of a
   dataset record, and that does not change when the record is edited.
2. `getSourceRecord` for a User_Content record SHALL return provenance with the content origin
   for user content, the verification status `unverified`, the language of the record, and the
   time it was created; its source name and attribution SHALL say that the user wrote it.
3. THE Reference_Client SHALL mark User_Content where it shows source and license (Platform
   Requirement 2.5).

### Requirement 3: Reading

**User Story:** As a learner, I want my entries to appear wherever dictionary entries appear.

#### Acceptance Criteria

1. THE Layered_Repositories SHALL return User_Content through every read of the `lexicon_core`
   repository interfaces that can hold it: lexeme by id and by lemma, senses of a lexeme, sense
   by id, translations of a sense or lexeme, examples of a sense or lexeme, and source records.
2. Senses of a dataset Lexeme SHALL be its pack senses in their order, followed by its User_Senses
   in the user's order.
3. Reads of dataset records with no User_Content SHALL return exactly what they return without
   this feature.
4. A User_Sense whose Host_Lexeme is not installed SHALL still be readable by its id, and SHALL
   keep a snapshot of the host headword for display.

### Requirement 4: Search and lookup

**User Story:** As a learner, I want to find my own words by typing them or tapping them in a
text.

#### Acceptance Criteria

1. Search SHALL match User_Entries by headword (exact, folded, prefix), and User_Senses and
   User_Translations by text, with the same match kinds and source and target language filters
   as dataset records.
2. Within the same match kind and field, User_Content SHALL rank before dataset records.
3. Autocomplete SHALL include User_Entry headwords.
4. Tap-to-look-up SHALL return User_Entries as candidates, and the User_Senses of a dataset
   candidate with its senses.
5. A multiword User_Entry SHALL be recognized as one token by tap-to-look-up after it is created,
   without reopening the SDK.
6. Search and lookup SHALL stay offline (Platform Requirement 5.11).

### Requirement 5: Learning

**User Story:** As a learner, I want to study my own words with flashcards.

#### Acceptance Criteria

1. Saving a User_Sense as vocabulary SHALL work like saving a dataset sense, including
   collections, tags, notes and flashcards.
2. WHEN a User_Sense is edited, saved items SHALL keep their snapshot until the user refreshes
   them, as for dataset senses.
3. WHEN a saved User_Sense is deleted, the saved item SHALL be marked orphaned and keep its
   snapshot; nothing of the user's learning data SHALL be deleted (Platform Requirement 3.10).

### Requirement 6: Storage and migration

**User Story:** As a learner, I want my words to survive app, dataset and pack updates.

#### Acceptance Criteria

1. User_Content SHALL be stored in the User_Database. Installing, updating or removing packs
   SHALL NOT change it (Pack Requirement 5).
2. Upgrading an existing User_Database SHALL add the User_Content tables with the migration
   rules of Platform Requirement 3.4 to 3.6; every existing row SHALL survive.
3. The User_Database backup and restore SHALL include User_Content.
4. User_Content SHALL NOT be sent to an AI provider or over the network by the SDK.

### Requirement 7: Quality

#### Acceptance Criteria

1. Property tests SHALL cover the requirements marked in the design, with at least 100 runs.
2. A User_Database with 10,000 User_Entries SHALL keep search and lookup within the latency
   budgets of Platform Requirement 5.12 and 6.12 on the benchmark device.
3. The SDK API SHALL change only by additions. `docs/sdk-design.md`, `docs/database-schema.md`,
   `docs/data-architecture.md`, the CHANGELOG and an ADR SHALL describe the feature.
