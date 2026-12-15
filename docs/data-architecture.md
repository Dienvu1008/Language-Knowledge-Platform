# Data Architecture

## Two databases
| | Knowledge_Database | User_Database |
|---|---|---|
| Content | Shared lexical data from a Dataset_Release | Saved vocabulary, collections, flashcards, history, consent, preferences, skill progress |
| Access | Read-only at runtime | Read-write |
| Lifecycle | Replaced wholesale per Dataset_Release | Migrated in place, never replaced by dataset updates |
| Schema source | `knowledge_schema.drift` | `user_schema.drift` |
| Drift class | `KnowledgeDatabase` | `UserDatabase` |

The files are physically separate, so a dataset swap cannot touch user data. User records reference Knowledge_Database rows by `Stable_Identifier` value in a plain text column. There is no cross-file foreign key (SQLite cannot enforce one across files). See [ADR 0002](adr/0002-two-databases.md).

## Dataset_Release installation
`KnowledgeDatabaseInstaller` copies a bundled or downloaded release into the writable directory, verifies its SHA-256 checksum against the release manifest, writes to a `.tmp` path and then `rename()`s over the active file. A failed verification leaves the previous Knowledge_Database active (Requirement 3.11).

## Language packs
The import pipeline still builds one full release. `split_release` splits it into **packs**, one Knowledge_Database file per language and tier (`en-core`, `en-ext`, `vi-full`), plus a `catalog.json` listing each pack's version, file, size, SHA-256, counts, licenses and dependencies. An `ext` pack depends on the `core` pack of its language. See [ADR 0009](adr/0009-language-packs.md).
- Every record is copied into the pack of the lexeme (or sense) it belongs to. A corpus sentence linked from several packs is copied into each of them with the same id.
- Gloss translations stay in the source-language pack, so `en-core` alone shows Vietnamese glosses. A sentence translation or a word relation can point into another language's pack. Such a Soft_Reference is left out when that pack is not installed.
- At runtime `KnowledgePackSet` opens each pack read-only on its own connection and combines the repositories, and `MultiPackSearchEngine` merges search results. Over the full Pack_Set every read equals the read on the unsplit release.
- `PackManager` installs (verify, copy to `.tmp`, re-verify, rename), updates and removes `<packId>.sqlite` files while the SDK is closed, then runs orphan handling across the remaining packs.
- A single file without `pack_info` (any release before format 3, or a full release) opens as the pack `legacy`.
- The private user dictionary is stored in the User_Database (schema version 2) and read in front of the packs by `LayeredRepositories`: ids starting with `u-` come from the user tables, user senses follow a dataset Lexeme's own senses, and user search results rank first within a match kind. Pack changes never touch it. See [ADR 0011](adr/0011-user-dictionary.md).
- `select_vocabulary` decides which lexemes go into `core` (about 20,000 Words) and `ext` (up to 100,000 Words). The rest are in no pack. See [ADR 0010](adr/0010-vocabulary-selection.md).
- Release 2026.12.14 has English, Vietnamese and German, split into `en-core`, `en-ext`, `vi-core`, `vi-ext`, `de-core` and `de-ext`. A German Lexeme holds the senses of both Wiktionaries. Indirect translations ("Haus" → English "house" → Vietnamese "nhà") are not stored: `PivotTranslations` reads them at runtime from the English pack's translations into German, found through `translation_fts`. See [ADR 0012](adr/0012-german.md).
- Release 2026.12.16 adds Chinese (`zh-core`, `zh-ext`). A Chinese Lexeme has the Simplified lemma, its Traditional spelling and pinyin as LexemeForms (`traditional`, `romanization`), and joins CC-CEDICT and both Wiktionaries by Simplified lemma and toneless pinyin. See [ADR 0013](adr/0013-chinese.md).
- Packs are format 4. An attribution text shared by every source record of a source, version, license and language is stored once in `source_attribution`, and those records keep an empty `attribution_text`. `getSourceRecord` returns the full text. Per-sentence Tatoeba credits stay on each record.
- Format 5 adds `word_frequency(language_code, word, zipf)` to the packs of a segmented language (Chinese): the Zipf value of each lemma and Traditional spelling in the pack, NULL when wordfreq has none. The SDK reads it at open for the Chinese segmenter; packs of other languages do not have the table.

## Orphan handling
After a swap, `OrphanResolver` checks every referenced `Stable_Identifier` against the new database. If an id is missing, it consults the release's `ID_REMAP` table (`id_remap.json`). A remap entry repoints the reference. Otherwise the item is flagged `is_orphaned` and keeps its headword and definition snapshot. Orphaning never deletes data.

## User_Database migration
`UserDatabaseMigrator` wraps Drift's `MigrationStrategy` with `stepByStep` migrations inside a single transaction. A failed step leaves the file byte-identical and reports `MigrationFailedError`. Migration tests load each prior exported schema snapshot and assert every row survives.

## Backup
`exportBackup` copies the User_Database SQLite file. `restoreBackup` replaces the file, guarded by the normal migration path.

## Offline guarantee
No operation on the critical path (search, lookup, native TTS, save, history) touches the network. A CI job runs these operations with network access disabled.
