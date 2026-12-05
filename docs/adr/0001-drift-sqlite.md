# ADR 0001: Use Drift over SQLite for persistence

Status: Accepted (approved by the user at the architecture review gate, task 3)

## Context
LKP needs an embedded, offline, cross-platform store with full-text search, schema migrations that preserve user data, and fast bulk import. Both Knowledge_Database and User_Database must be opened from Dart packages, including a command-line import tool.

## Options considered
1. Raw SQLite through the `sqlite3` package.
2. Drift (typed layer over the same SQLite engine).

### Evaluation (Requirement 19.5)

| Criterion | SQLite (raw, `sqlite3` package) | Drift |
|---|---|---|
| Size | Native engine only | Same engine. Adds generated Dart code (a few hundred KB), no extra native size |
| Full-text search | FTS5 via raw SQL | FTS5 via `.drift` files with the `fts5` module option, with typed row classes |
| Indexing | Manual `CREATE INDEX` | Declared on tables (`@TableIndex`) or in `.drift` files. Same SQL emitted |
| Migrations | Hand-written `onUpgrade` and version checks | `MigrationStrategy`, `Migrator`, `stepByStep`, and schema snapshots via `drift_dev schema generate` that tests can verify from every prior version (supports Requirement 18.7) |
| Offline performance | Native, no network | Identical, since it is a layer over the same engine |
| Import performance | Prepared statements, full batching control | `batch()` wraps prepared statements in a transaction. Reported by the community to be within a few percent of raw for bulk insert when using `batch()` rather than row-by-row `insert()`. To be confirmed by our own import benchmark |
| Cross-platform | `sqlite3` ships binaries for Android, iOS, macOS, Windows, Linux | Same package underneath, plus `drift_flutter` for platform setup |
| Concurrency | Single writer, multiple readers. Manual connection management per isolate | `NativeDatabase.createInBackground` runs on a background isolate with a stream-based query API |
| Versioning and schema tooling | None | `drift_dev` exports and verifies schema snapshots per version |

## Decision
Use Drift. Compile-time-checked queries, typed FTS5 bindings and schema-snapshot migration tests justify the generated-code overhead. Raw `sqlite3` stays available through Drift's raw SQL support for queries Drift cannot express.

## Consequences
- Positive: fewer runtime SQL errors, migration tests that satisfy Requirement 18.7, background-isolate execution.
- Negative: a code-generation step (`build_runner`) in `lexicon_data`, and a dependency on Drift's release cadence.
- Drift types must not leak: repositories map rows to `lexicon_core` entities, and the SDK exposes no Drift types (Requirement 16.2).
- Import throughput must be verified by the benchmark suite. If `batch()` is too slow, the pipeline can use raw `sqlite3` for bulk writes without changing the schema.
