# Performance Strategy

## Budgets
| Operation | Target | Condition |
|---|---|---|
| Search (Requirement 5.12) | p95 within 100 ms | Knowledge_Database of 100,000 Lexemes |
| Lookup (Requirement 6.12) | p95 within 50 ms | 100,000 Lexemes |

The latency targets apply only to a dataset of exactly 100,000 Lexemes (Requirement 6.13). Benchmarks record device identifier and dataset size.

## Techniques
- FTS5 virtual tables built at import time, with precomputed folded columns, so no runtime transformation. See [ADR 0003](adr/0003-fts5-search.md).
- Exact matches use an indexed B-tree lookup before FTS and always rank first.
- Fuzzy suggestions use a trigram FTS5 table to get candidates, then a bounded Damerau-Levenshtein filter (distance at most 2). This avoids a full headword scan. `spellfix1` is not used since it is not bundled by default in `sqlite3_flutter_libs`.
- Empty or whitespace queries return before touching the database.
- Drift runs the database on a background isolate (`NativeDatabase.createInBackground`), so queries stay off the UI thread.
- Import uses Drift `batch()` inside transactions.
- Knowledge_Database is read-only, so no triggers or write locking at runtime.

## Verification
- `benchmark/` suite using `package:benchmark_harness` against a generated 100,000-Lexeme fixture, covering search, autocomplete, lookup and import. Results go into a checked-in benchmark log.
- CI runs a benchmark smoke test. The full suite must pass before a phase is reported complete.
- Offline test job runs the critical-path operations with network access disabled.
