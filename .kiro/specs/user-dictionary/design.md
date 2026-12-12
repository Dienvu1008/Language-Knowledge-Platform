# Design Document: Private user dictionary

Status: approved by the user (D1 to D10), 2026-12-12.

## Overview

```mermaid
flowchart LR
  subgraph User_Database
    UE[user_entry] --- US[user_sense] --- UT[user_translation]
    US --- UX[user_example]
  end
  subgraph Packs
    P1[en-core] & P2[en-ext] & P3[vi-core]
  end
  UDS[UserDictionaryStore\nwrites + reads] --> User_Database
  KPS[KnowledgePackSet] --> Packs
  UDS & KPS --> LR[Layered_Repositories]
  LR --> LK[lookup] & LE[learning] & SK[sdk.knowledge]
  UDS --> USE[UserDictionarySearchEngine]
  KPS --> MPS[pack search engines]
  USE & MPS --> MS[MultiPackSearchEngine]
  SDK[sdk.userDictionary] --> UDS
```

User_Content lives in new tables of the User_Database (schema version 2). A
`UserDictionaryStore` in `lexicon_data` writes them and implements the `lexicon_core` repository
interfaces over them. `LayeredRepositories` puts the store in front of the Pack_Set, the same way
`KnowledgePackSet` combines packs, so lookup, learning and `sdk.knowledge` see User_Content with
no change to their code. Search gets one more engine, over the user tables, merged by
`MultiPackSearchEngine`. The SDK exposes writes as `sdk.userDictionary`.

## Decisions

| # | Question | Options | Proposal | Why |
|---|---|---|---|---|
| D1 | Where User_Content is stored | (a) new tables in the User_Database (schema version 2); (b) a third SQLite file | **(a)** | The User_Database already survives dataset and pack updates, has migrations, backup and restore. A third file would need all of that again. |
| D2 | What a user can add | (a) entries with senses, translations and examples, plus senses on a dataset Lexeme and translations on a dataset WordSense; (b) only stand-alone entries | **(a)** | Adding one's own meaning or translation to a word that exists ("bank" in a finance course) is as common as adding a missing word. Both use the same tables. |
| D3 | Identifiers | (a) `u-` followed by a random UUID v4, for every User_Content record; (b) plain UUID v4 | **(a)** | Dataset ids are UUID v5 with no prefix, so a `u-` id can never collide, and readers route by prefix without a query per pack. `StableId` accepts any non-blank value. |
| D4 | Content origin | (a) add `ContentOrigin.userCreated`; (b) reuse `ContentOrigin.humanAuthored` | **(a)** | `humanAuthored` means editorial content of a Dataset_Release. The app must tell "you wrote this" from "an editor wrote this". Adding an enum value is additive in the API but can break an exhaustive `switch` in an app; the CHANGELOG says so. |
| D5 | Provenance of User_Content | (a) no `source_record` rows: `getSourceRecord(u-...)` builds the provenance from the record (source name "User dictionary", license id `LicenseRef-User-Content`, attribution "Added by you", origin `userCreated`, status `unverified`, created time); (b) store a source record per row | **(a)** | Nothing in it differs between records except the time, which the row already has. Each record's `sourceRecordId` is its own id with the prefix `u-src-`. |
| D6 | Ranking in search | (a) User_Content first within the same match kind and field; (b) mixed by headword like pack results | **(a)** | A user who wrote an entry looks for it first. Exact matches still beat prefix matches, so a user prefix match never hides a dataset exact match. |
| D7 | Multiword User_Entries in tap-to-look-up | (a) after a create, edit or delete of a multiword User_Entry, the SDK registers its language's tokenizer again with the updated headword set; (b) only at the next open | **(a)** | Requirement 4.5. Rebuilding one language's multiword set from memory takes milliseconds; the pack headwords are kept from the open. |
| D8 | Deleting a User_Sense that is saved | (a) the saved item is marked orphaned and keeps its snapshot; (b) the saved item and its flashcard are deleted | **(a)** | Same rule as a dataset sense that disappears (Platform Requirement 3.10): learning data is never deleted as a side effect. The user can remove the saved item. |
| D9 | User_Sense on a dataset Lexeme whose pack is removed | (a) kept, readable by id with a host headword snapshot, left out of the host's sense list until the pack is back; (b) deleted with the pack | **(a)** | Removing a pack must not delete user data (Requirement 6.1). Installing the pack again shows the sense under its host. |
| D10 | SDK surface | (a) `sdk.userDictionary` (`SdkUserDictionary`) with a new capability `SdkCapability.userDictionary`, available when a User_Database is open; (b) methods on `sdk.learning` | **(a)** | Dictionary content is not learning data, and an app may offer one without the other. Like D4, a new `SdkCapability` value is additive but can break an exhaustive `switch`. |

## Data model (User_Database schema version 2)

```sql
CREATE TABLE user_entry (
  id TEXT NOT NULL PRIMARY KEY,           -- 'u-' + UUID v4
  lemma TEXT NOT NULL,
  folded_lemma TEXT NOT NULL,             -- same folding as the Knowledge_Database
  language_code TEXT NOT NULL,
  part_of_speech TEXT NOT NULL,
  created_at DATETIME NOT NULL,
  last_modified DATETIME NOT NULL
);
CREATE INDEX idx_user_entry_lemma ON user_entry (language_code, lemma);
CREATE INDEX idx_user_entry_folded ON user_entry (language_code, folded_lemma);

CREATE TABLE user_sense (
  id TEXT NOT NULL PRIMARY KEY,
  lexeme_id TEXT NOT NULL,                -- a user_entry id, or a dataset Lexeme id (no FK)
  host_headword_snapshot TEXT,            -- set when lexeme_id is a dataset Lexeme
  host_language_code TEXT,
  definition_text TEXT NOT NULL,
  definition_language_code TEXT NOT NULL,
  sense_order INTEGER NOT NULL,           -- order among the user senses of the lexeme
  created_at DATETIME NOT NULL,
  last_modified DATETIME NOT NULL
);
CREATE INDEX idx_user_sense_lexeme ON user_sense (lexeme_id, sense_order);

CREATE TABLE user_translation (
  id TEXT NOT NULL PRIMARY KEY,
  word_sense_id TEXT NOT NULL,            -- a user_sense id, or a dataset WordSense id
  target_text TEXT NOT NULL,
  folded_target_text TEXT NOT NULL,
  target_language_code TEXT NOT NULL,
  created_at DATETIME NOT NULL,
  last_modified DATETIME NOT NULL
);
CREATE INDEX idx_user_translation_sense ON user_translation (word_sense_id);

CREATE TABLE user_example (
  id TEXT NOT NULL PRIMARY KEY,
  word_sense_id TEXT NOT NULL REFERENCES user_sense (id),
  sentence_text TEXT NOT NULL,
  language_code TEXT NOT NULL,
  created_at DATETIME NOT NULL,
  last_modified DATETIME NOT NULL
);
CREATE INDEX idx_user_example_sense ON user_example (word_sense_id);
```

- Ids pointing into packs are plain TEXT with no foreign key, as for saved items (Platform
  Requirement 3.7).
- Text search over the user tables uses `LIKE` on the folded columns, not FTS5: 10,000 entries
  scan in a few milliseconds, and FTS tables would complicate migration and backup. Task 7
  measures it (Requirement 7.2); an FTS table can be added in a later schema version if needed.
- Limits: lemma 200 characters, definition and example 2,000, translation 500, part of speech 40.

## Components

**`UserDictionaryStore`** (`lexicon_data`):
- Writes: `createEntry`, `updateEntry`, `deleteEntry`, `addSense(lexemeId, ...)`, `updateSense`,
  `moveSense`, `deleteSense`, `addTranslation(wordSenseId, ...)`, `updateTranslation`,
  `deleteTranslation`, `addExample`, `updateExample`, `deleteExample`. Each validates through the
  `lexicon_core` constructors and returns `Result`.
- `addSense` on a dataset Lexeme takes the host from the Layered_Repositories, so a missing host
  is a `NotFoundError`, and stores the host headword snapshot.
- `deleteSense` and `deleteEntry` mark saved items of the deleted senses orphaned in the same
  transaction (D8).
- Reads: implements `LexemeRepository`, `WordSenseRepository`, `TranslationRepository` and
  `ExampleRepository` over the user tables; pronunciation and relation reads return empty lists.

**`LayeredRepositories`** (`lexicon_data`): combines the store and the Pack_Set repositories.
- An id with the prefix `u-` is read from the store only; others from the Pack_Set only.
- `findByLemma`: user entries first, then pack lexemes, as one list.
- `getByLexeme` (senses): pack senses, then user senses, renumbered so `senseOrder` is
  continuous. Translations and examples of a dataset sense: pack rows, then user rows.
- `getSourceRecord(u-src-...)`: the provenance of D5.
- With no User_Content the result of every read is the Pack_Set's own (Requirement 3.3).

**`UserDictionarySearchEngine`** (`lexicon_search`): `search` and `autocomplete` over the user
tables, producing `SearchResult`s with the same match kinds, fields and filters.
`MultiPackSearchEngine` gains an optional `preferred` engine index: results of that engine come
first within the same match kind and field (D6).

**SDK** (`lexicon_sdk`):
- `SdkUserDictionary` with the write operations above plus `listEntries(language?)`.
- `openFiles` and `openPacks` build the store when a User_Database is given, wrap the repositories
  in `LayeredRepositories`, and add the user search engine.
- After a write that adds, renames or removes a multiword User_Entry, the SDK registers that
  language's tokenizer again with pack and user multiword headwords (D7).
- `SdkCapability.userDictionary` (D10). `ContentOrigin.userCreated` in `lexicon_core` (D4).

**Reference_Client**: an "Add word" action on a not-found lookup and on the search screen, an
"Add my meaning" action on an entry, a "My entry" badge on User_Content, and edit and delete for
User_Content. Minimal screens, to exercise the SDK.

## Correctness properties

Each property is a `glados` test with at least 100 runs, tagged
`// Feature: user-dictionary, Property UD<n>: <title>`.

- **UD1 Layered reads.** For random packs and random User_Content, every read of the
  Layered_Repositories equals the pack read followed by the user rows defined above; with no
  User_Content it equals the pack read (Requirements 3.1 to 3.3).
- **UD2 Write round trip.** After any random sequence of creates, edits, moves and deletes, the
  reads return exactly the records a simple in-memory model holds (Requirements 1.1 to 1.5).
- **UD3 Search.** Every User_Entry whose headword equals, folds to or starts with the query is
  returned with the right match kind, and before dataset results of the same kind and field
  (Requirements 4.1, 4.2).
- **UD4 Learning data survives.** Deleting User_Content never deletes a saved item, flashcard or
  review; saved items of deleted senses are orphaned with their snapshots (Requirement 5.3).
- **UD5 Migration.** A random version 1 User_Database migrates to version 2 with every row
  unchanged, and the new tables empty (Requirement 6.2).

## Error handling

- Invalid input: `ValidationError` with the field name, nothing stored.
- Unknown id on update or delete, or a missing host: `NotFoundError`.
- Storage failures: converted to `LkpError` at the SDK boundary, as elsewhere.
- No User_Database: `sdk.userDictionary` operations return `CapabilityUnavailableError`.

## Testing

- Unit tests for the store (validation, cascade delete, orphaning), for layered reads with a
  missing host pack, for the search engine and for the SDK wiring.
- Property tests UD1 to UD5.
- Migration test from the exported version 1 schema snapshot (existing drift schema tests).
- Benchmark: 10,000 random User_Entries in the benchmark fixture, search and lookup latencies
  (Requirement 7.2).
- Reference_Client widget tests for add, edit, delete and the badge.
