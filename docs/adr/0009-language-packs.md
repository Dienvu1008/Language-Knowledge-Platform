# ADR 0009: Language packs

Status: Accepted (decisions D1 to D9 approved by the user, 2026-12-10)

## Context
A Dataset_Release was one Knowledge_Database file. Release 2026.12.10 is 3.97 GB for English and Vietnamese. The product plan needs releases with three or four languages, up to about 100,000 words per language in a core and an extended tier, and media later. Users should install only the languages and tiers they need.

Spec: `.kiro/specs/language-packs/`.

## Options considered
- **Granularity:** one file per language and tier; per language pair; per topic.
- **Querying several files:** one connection with `ATTACH`; one connection per pack with composite repositories in Dart.
- **Records used by two tiers (corpus sentences):** a copy in every pack that links them; one copy and a cross-pack join.
- **Translations into another language:** kept in the source-language pack; separate bridge packs per pair.
- **Self-description:** a `pack_info` table plus a manifest; the manifest only.
- **Split mechanics:** SQL `INSERT ... SELECT` from the attached full release; re-running the import per pack.
- **Installing:** files are replaced while the SDK is closed; hot-swapping packs in an open SDK.
- **Search merge:** global re-ranking with cross-pack `bm25`; merging each pack's ranked list.

## Decision
- **D1 Packs.** One file per (language, tier), Pack_Id `<language>-<tier>`. Tiers are `core`, `ext` (depends on the `core` pack of its language) and `full`.
- **D2 Querying.** Each pack is its own read-only `KnowledgeDatabase` with its own `KnowledgeRepositories`. `KnowledgePackSet` combines them:
  - reads by id take the first pack that has the record;
  - lookups by lemma or form are unioned, deduplicated by id and sorted by id, like the single-file query;
  - reads by owner (senses, forms, translations, pronunciations, examples, relations) concatenate the packs, since only the owner's pack has rows;
  - sentence translations collect the target ids from every pack holding the sentence, then read each target from the packs that hold it.
- **D3 Shared corpus sentences** are copied, as identical rows with the same id, into every pack holding a link to them.
- **D4 Translations** stay in the source-language pack and are always shown. Only sentence translations and relations can point into another pack (Soft_References).
- **D5 Format 3.** A `pack_info` table (Pack_Id, version, language, tier, dependencies, source release, format version) and a `<packId>_manifest.json`. `user_version` stays 1. A full release has an empty `pack_info`; a file without rows opens as the pack `legacy`.
- **D6 Splitter.** `split_release` copies rows with `INSERT ... SELECT` in Stable_Identifier order, rebuilds the FTS and trigram tables from the pack's own rows, runs `VACUUM`, hashes the file and writes `catalog.json`.
- **D7 `PackManager`** installs, updates and removes `<packId>.sqlite` files while the SDK is closed, then resolves saved vocabulary across the whole Pack_Set.
- **D8 Legacy files** open as one pack, so format 1 and 2 releases and existing code keep working.
- **D9 Search.** `MultiPackSearchEngine` asks each pack for `limit` results and merges by match kind and field. Headword matches (score 0) are then ordered by headword and id, as in one file. Full-text matches are ordered by their position in their pack's list and then pack order. Spelling suggestions are ordered by edit distance, and dropped when any pack has an exact headword.

Implementation choices made within the approved design:
- The splitter library is in `lexicon_data` (`package:lexicon_data/pack_tools.dart`), and the CLI is in `import_pipeline/bin/split_release.dart`. With the library in `lexicon_data`, the tests of `lexicon_search`, `lexicon_sdk` and the Reference_Client can build real packs without breaking the layering rules.
- Every Hard_Reference must resolve in the pack itself, since each record is copied into its owner's pack. That is stricter than "the pack or its dependencies". `word_relation.to_lexeme_id` and `example_translation.translation_example_id` are Soft_References and are not checked.
- A language is split into `core` and `ext` only when the Tier_Assignment puts at least one of its lexemes in `core`. Otherwise it gets one `full` pack. `--default-tier core|ext` places the unlisted lexemes of a split language.
- A source record is copied only into the packs whose rows reference it. Source records that no row references (179,690 in 2026.12.10, left by the Kaikki import) are in no pack. `compareSplit(referencedSourceRecordsOnly: true)` and `unreferencedSourceRecords` check and report them.
- The small reference tables `language` and `dataset_release` are copied into every pack. `id_remap` rows go to the pack holding their new id.
- `PackManager` takes the User_Database file, not a Drift object, so the SDK exports it without exposing Drift types. `install` accepts the Pack_Ids installed in the same batch (`installingWith`) for dependency checks.
- The SDK registers tokenizers and multiword headwords for the installed languages. A single legacy file keeps the English and Vietnamese tokenizers, as before.
- Property tests use random releases written directly with SQL (`package:lexicon_data/pack_testing.dart`). They fill every table, including forms, relations and media, and they run faster than building through the import pipeline.

## Consequences
- Adding a language means adding its packs. The pairs do not need to be rebuilt.
- An id read costs one indexed query per installed pack, about 10 at most.
- `bm25` scores are per pack, so the order of full-text matches can differ from the unsplit release. Exact and prefix matches are the same set in the same order (property LP6).
- Removing a pack orphans the saved items whose sense it held, with their snapshots, and installing it again un-orphans them (property LP7).
- An app must close the SDK before running `PackManager`, then reopen it with `PackManager.installedFiles()`.
- A corpus sentence linked from two tiers is stored twice, with its source record. Sizes of the 2026.12.10 trial split are in `docs/implementation-status.md`.
