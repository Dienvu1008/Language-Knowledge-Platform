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

## Orphan handling
After a swap, `OrphanResolver` checks every referenced `Stable_Identifier` against the new database. If an id is missing, it consults the release's `ID_REMAP` table (`id_remap.json`). A remap entry repoints the reference. Otherwise the item is flagged `is_orphaned` and keeps its headword and definition snapshot. Orphaning never deletes data.

## User_Database migration
`UserDatabaseMigrator` wraps Drift's `MigrationStrategy` with `stepByStep` migrations inside a single transaction. A failed step leaves the file byte-identical and reports `MigrationFailedError`. Migration tests load each prior exported schema snapshot and assert every row survives.

## Backup
`exportBackup` copies the User_Database SQLite file. `restoreBackup` replaces the file, guarded by the normal migration path.

## Offline guarantee
No operation on the critical path (search, lookup, native TTS, save, history) touches the network. A CI job runs these operations with network access disabled.
