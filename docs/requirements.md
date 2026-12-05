# Requirements Summary

The authoritative text is `.kiro/specs/language-knowledge-platform/requirements.md`. This page summarizes it and maps each requirement to the document that explains the design.

| # | Requirement | Design document |
|---|---|---|
| 1 | Multilingual lexical model | [domain-model.md](domain-model.md) |
| 2 | Data provenance | [domain-model.md](domain-model.md), [database-schema.md](database-schema.md) |
| 3 | Separation of shared and user data | [data-architecture.md](data-architecture.md), [adr/0002](adr/0002-two-databases.md) |
| 4 | Import pipeline | [data-import-pipeline.md](data-import-pipeline.md), [data-sources-and-licensing.md](data-sources-and-licensing.md) |
| 5 | Dictionary search | [performance-strategy.md](performance-strategy.md), [adr/0003](adr/0003-fts5-search.md) |
| 6, 7 | Interactive lookup, lookup session | [interactive-lookup.md](interactive-lookup.md) |
| 8 | Lookup history | [interactive-lookup.md](interactive-lookup.md), [learning-engine.md](learning-engine.md) |
| 9, 10, 11 | TTS, ASR boundary, speech privacy | [speech-engine.md](speech-engine.md), [security-and-privacy.md](security-and-privacy.md) |
| 12, 13 | Saved vocabulary, flashcards and SRS | [learning-engine.md](learning-engine.md), [adr/0004](adr/0004-sm2-behind-srsalgorithm.md) |
| 14 | AI boundaries | [ai-engine.md](ai-engine.md), [adr/0005](adr/0005-ai-adapter-only-mvp.md) |
| 15 | Grammar and media integration points | [grammar-integration.md](grammar-integration.md) |
| 16 | SDK and package boundaries | [package-architecture.md](package-architecture.md), [sdk-design.md](sdk-design.md), [adr/0006](adr/0006-package-layering.md) |
| 17 | Reference client | [architecture.md](architecture.md) |
| 18 | Quality, testing, diagnostics | [performance-strategy.md](performance-strategy.md), [security-and-privacy.md](security-and-privacy.md) |
| 19 | Documentation and phase gates | [README.md](README.md), [roadmap.md](roadmap.md) |
| 20 | Extensibility constraints | [architecture.md](architecture.md), [roadmap.md](roadmap.md) |

## Phase gates (Requirement 19)
Decisions that affect architecture, compatibility, data integrity, licensing or product direction need explicit user approval before implementation. When the architecture review gate is reached, large-scale implementation halts until the user approves, even if approval was given in advance.
