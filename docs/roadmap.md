# Roadmap

Tasks are grouped as Foundation, MVP, Post-MVP and Future. Detailed task plans live in `docs/planning`.

## Foundation
- Mono-repo and package skeletons, analysis options, layering check, CI.
- Architecture documentation and ADRs (this directory).
- **Architecture review gate**: large-scale implementation halts until the user approves, even if approval was given in advance (Requirement 19.7, 19.9).

## MVP
- `lexicon_core` model, `LanguageStrategy` and registry.
- `lexicon_data`: both Drift schemas, repositories, installer, migrator, orphan resolver.
- `import_pipeline` with the Kaikki/Wiktextract adapter, first English–Vietnamese Dataset_Release.
- `lexicon_search` (exact, prefix, fuzzy, translation, definition, diacritic folding, multiword).
- `lexicon_interactive_text`: tokenization, lookup, `LookupSession`, history.
- `speech_engine`: native TTS chain, ASR and assessor interfaces.
- `learning_engine`: saved vocabulary, collections, SM-2 flashcards, backup.
- `ai_engine` interfaces and adapter contract only.
- `lexicon_sdk` and `reference_client`.
- Tests: unit, property (Glados), integration, import, migration, offline, benchmarks.

## Post-MVP
- Tatoeba adapter (example sentences) and Wikimedia Commons adapter (audio).
- Wikidata Lexemes adapter for word relations.
- Cloud TTS and ASR provider adapters with consent flow.
- First production AI provider adapter, with unverified-by-default content.
- FSRS as an alternative `SrsAlgorithm`.
- Sync, using `id` and `last_modified` already present on writable records.

## Future
- Grammar package (rules, patterns, lessons, exercises) populating the reserved `GRAMMAR_LINK` table. See [grammar-integration.md](grammar-integration.md).
- Media package populating `MEDIA_LINK`.
- Production pronunciation assessor.
- Additional language pairs, delivered as data plus optional `LanguageStrategy` implementations.
