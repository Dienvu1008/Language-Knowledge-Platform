# ADR 0002: Separate Knowledge_Database and User_Database

Status: Accepted (approved by the user at the architecture review gate, task 3)

## Context
Shared dictionary data is replaced wholesale with each Dataset_Release. User data (saved words, flashcards, history, consent) must never be lost by a dataset update (Requirement 3).

## Options considered
1. One database with shared and user tables, updated by per-release migrations.
2. One database, with shared data replaced table by table.
3. Two physical SQLite files, with no cross-file foreign keys.
4. Two files joined with `ATTACH` and cross-database queries.

## Decision
Option 3: two files, two Drift database classes (`KnowledgeDatabase` from `knowledge_schema.drift`, opened read-only; `UserDatabase` from `user_schema.drift`, read-write), versioned independently. User rows reference Knowledge rows by Stable_Identifier in a plain text column. Saved items keep a headword and definition snapshot.

## Consequences
- A dataset swap is a file replacement (`.tmp` then `rename`) and cannot touch user data. A failed verification keeps the previous file.
- Referential integrity across files is not enforced by SQLite. `OrphanResolver` handles it after each swap using `ID_REMAP`, or flags items as orphaned while keeping their snapshot.
- Queries that need both sides (for example a saved item's current definition) are done in application code with two lookups, not a SQL join.
- Backup is a copy of the User_Database file only.
- Two schemas and two migration paths to maintain, but only the User_Database ever needs data-preserving migrations.
