# ADR 0003: Use SQLite FTS5 for dictionary search

Status: Accepted (approved by the user at the architecture review gate, task 3)

## Context
Search must be offline and forgiving: exact, prefix, fuzzy, translation, definition, diacritic-insensitive and multiword queries, within 100 ms p95 at 100,000 Lexemes (Requirement 5).

## Options considered
1. SQLite FTS5 virtual tables.
2. `LIKE` queries over indexed columns.
3. An embedded search engine (for example a Rust or Lucene-style library).
4. An in-memory index built at app start.

## Decision
Use FTS5 virtual tables (`lexeme_fts`, `translation_fts`, `definition_fts`) plus a trigram table `lemma_trigram`, all built at import time during Publish. Because Knowledge_Database is read-only, no runtime triggers are needed.
- Exact matches use a normal indexed lookup first and always rank above FTS hits.
- `bm25()` ranks FTS matches. An exact-diacritic match outranks a folded-only match.
- `folded_lemma` and `folded_text` columns are precomputed at import time for Vietnamese diacritic folding.
- Fuzzy suggestions take candidates from the trigram table, then apply a bounded Damerau-Levenshtein filter (distance at most 2). `spellfix1` is not used because it is not bundled by default.
- Multiword lemmas are indexed as a single token as well as separate tokens.
- Tokenizer: `unicode61 remove_diacritics 0`, since folding is handled explicitly.

## Consequences
- No extra native dependency, and the index ships inside the Dataset_Release.
- Database size grows by the index. Measure this in the 100,000-Lexeme benchmark.
- The import pipeline owns index construction, and the folding table must be identical in the pipeline and in query-time folding.
- Latency targets are validated by benchmarks, not asserted by design.
