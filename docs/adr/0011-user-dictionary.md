# ADR 0011: Private user dictionary

Status: Accepted (decisions D1 to D10 approved by the user, 2026-12-12)

## Context
Packs hold at most 100,000 words per language, chosen by frequency (ADR 0010). Learners meet words that are in no pack, and want their own meaning or translation for words that are. User content must survive pack and dataset updates and must never leave the device.

Spec: `.kiro/specs/user-dictionary/`.

## Options considered
- **Storage:** new tables in the User_Database; a third SQLite file.
- **Scope:** stand-alone entries only; entries plus meanings and translations attached to dataset records.
- **Identity:** a `u-` prefix on a random UUID v4; plain UUID v4.
- **Content origin:** a new `ContentOrigin.userCreated`; reuse `humanAuthored`.
- **Provenance:** synthesized from the record; a stored `source_record` per row.
- **Ranking:** user results first within a match kind; mixed with pack results.
- **Multiword entries:** tokenizer rebuilt after a write; only at the next open.
- **Deleting a saved user sense:** orphan the saved item; delete it.
- **Host pack removed:** keep the user sense with a headword snapshot; delete it.
- **SDK surface:** `sdk.userDictionary` with its own capability; methods on `sdk.learning`.

## Decision
- **D1** Tables `user_entry`, `user_sense`, `user_translation` and `user_example` in the User_Database, schema version 2. The upgrade only adds tables.
- **D2** A user can add entries with senses, translations and examples, a sense to a dataset Lexeme, and a translation to a dataset WordSense. Dataset records are never changed.
- **D3** Every User_Content id is `u-` + UUID v4 (`UserContentIds`). Readers route by the prefix: a `u-` id is read from the user tables only.
- **D4** `ContentOrigin.userCreated`.
- **D5** No `source_record` rows. A record's `sourceRecordId` is `u-src-` + its id, and `getSourceRecord` returns "User dictionary", `LicenseRef-User-Content`, "Added by you", `userCreated`, `unverified` and the creation time.
- **D6** `MultiPackSearchEngine(preferred:)`: results of the user engine come first within the same match kind and field.
- **D7** After a create, rename or delete of a multiword User_Entry, the SDK registers the built-in tokenizer of that language again with the pack and user multiword headwords.
- **D8** Deleting a saved User_Sense marks its saved item orphaned; the snapshot, flashcard and reviews stay.
- **D9** A User_Sense whose Host_Lexeme is not installed keeps a host headword snapshot, is readable by id, and is left out of the host's sense list until the pack is back.
- **D10** `sdk.userDictionary` (`SdkUserDictionary`) and `SdkCapability.userDictionary`, available when a User_Database is open.

Implementation choices made within the approved design:
- `UserDictionaryStore` (`lexicon_data`) writes and implements the `lexicon_core` repositories over the user tables. `LayeredRepositories` puts it in front of the Pack_Set, so lookup, learning and `sdk.knowledge` needed no change.
- NFC normalization and Diacritic_Folding are passed in (`UserTextRules`): the SDK gives the store `lexicon_search`'s `normalizeQuery` and `foldDiacritics`, so `lexicon_data` keeps its dependencies.
- `UserDictionarySearchEngine` (`lexicon_search`) matches headwords by folded range, and translations and definitions with `LIKE` scans. The benchmark with 10,000 User_Entries stays within the latency budgets (`docs/implementation-status.md`), so no FTS table was added.
- User_Translations always name their sense, and User_Examples belong to User_Senses, so lexeme-level reads return no user rows.
- `UserDatabaseMigrator` now applies the platform's own steps (`userMigrationSteps`) by default.

## Consequences
- Pack installs, updates and removals never touch User_Content; the User_Database backup carries it.
- An app with an exhaustive `switch` over `ContentOrigin` or `SdkCapability` must add a case. The CHANGELOG says so.
- User translations on dataset senses and user senses on dataset Lexemes appear only while their pack is installed.
- Search over the user tables scans them; a much larger user dictionary would need an FTS table in a later schema version.
