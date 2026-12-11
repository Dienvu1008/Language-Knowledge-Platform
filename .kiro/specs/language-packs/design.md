# Design Document: Language packs

## Overview

The pipeline still builds one full release. A new `split_release` tool reads it and writes one
**pack** per (language, tier), together with a **catalog**.

At runtime the SDK opens each installed pack as its own read-only Knowledge_Database and
puts composite repositories and a composite search engine in front of them. Lookup, learning and
the Reference_Client work unchanged through those interfaces.

A `PackManager` installs, updates and removes pack files while the SDK is closed. Afterwards it
resolves saved vocabulary against the whole Pack_Set.

```mermaid
flowchart LR
  B[import: full release\n2026.12.10] --> S[split_release\n+ Tier_Assignment]
  S --> P1[en-core.sqlite] & P2[en-ext.sqlite] & P3[vi-core.sqlite] & C[catalog.json]
  subgraph App
    M[PackManager\ninstall / update / remove] --> D[(packs/)]
    D --> K[KnowledgePackSet\none read-only DB per pack]
    K --> R[Composite repositories\n+ MultiPackSearchEngine]
    R --> SDK[LexiconSdk: search, lookup,\nexamples, learning]
  end
```

## Decisions

| # | Question | Options | Decision | Why |
|---|---|---|---|---|
| D1 | Pack granularity | (a) one file per language and tier; (b) per language pair; (c) per topic | **(a)** | Adding a language means adding its packs, not rebuilding pairs. Tiers give the 20k core / 100k extended split. Topic packs can come later as extra tiers. |
| D2 | How packs are queried | (a) one connection with `ATTACH`; (b) one connection per pack and composite repositories in Dart | **(b)** | Reuses `KnowledgeRepositories` and `KnowledgeSearchEngine` per pack unchanged. Avoids SQLite's default limit of 10 attached databases and dynamic `UNION` SQL. A pack can be closed or replaced on its own. The cost is about N indexed reads per id lookup, with N installed packs (around 10). |
| D3 | Records used by two tiers | (a) copy the corpus sentence into every pack that links it; (b) one copy plus a cross-pack join | **(a)** | Keeps every pack query inside one file. The copies are identical rows with the same id, so lossless union and dedupe still hold. Volume is small (about 28k sentences). |
| D4 | Translations into another language | (a) keep them in the source-language pack, always visible; (b) separate bridge packs per pair | **(a)** | A translation is text plus a language code, so it needs no target pack. `en-core` alone shows Vietnamese and German glosses. Apps may filter by language. |
| D5 | Self-description | (a) a `pack_info` table plus a manifest file; (b) the manifest only | **(a)** | The SDK can verify a file it is given (Pack_Id, dependencies) without trusting a side file. This is format 3, additive, with `user_version` still 1. |
| D6 | Split mechanics | (a) SQL `INSERT ... SELECT` from the attached source, filtered by a temp table of lexeme ids in the pack; (b) re-run the import per pack | **(a)** | Memory stays bounded, every pack has the same ids, and a split takes minutes instead of a 34-minute import. Row order is by Stable_Identifier, then `VACUUM`, which is deterministic. |
| D7 | Installing while the SDK is open | (a) `PackManager` works on files while the SDK is closed; (b) hot-swap packs in an open SDK | **(a)** | Simple and safe on every platform, Windows included, where open files cannot be replaced. Apps close the SDK, run the manager and reopen. Hot-swap can be added later. |
| D8 | Legacy files | Open a file without `pack_info` as a synthetic pack `legacy`, with languages read from `lexeme` | as stated | Format 1 and 2 releases and every existing test keep working (Requirement 6). |
| D9 | Search merge | (a) global re-ranking with cross-pack scores; (b) merge each pack's ranked list by match tier, then by position in the pack | **(b)** | bm25 is not comparable across FTS tables. Match tiers (exact, exact diacritics, prefix, fuzzy, score) are comparable, which keeps the existing guarantee that exact matches come first. |

## Components

### Pack format (`lexicon_data`)

```sql
-- format 3
CREATE TABLE pack_info (
    pack_id TEXT NOT NULL PRIMARY KEY,   -- e.g. en-core
    pack_version TEXT NOT NULL,          -- e.g. 2026.12.10
    language_code TEXT NOT NULL,
    tier TEXT NOT NULL,                  -- core | ext | full
    depends_on TEXT NOT NULL,            -- JSON array of Pack_Ids
    source_release TEXT NOT NULL,        -- version of the full release
    format_version INTEGER NOT NULL
);
```

The table always has exactly one row in a pack, and it is absent in a legacy release.
`KnowledgeDatabase.formatVersion` becomes 3. The Dart type `PackInfo` mirrors the row.

Pack file name: `knowledge_<packId>_<version>.sqlite`. The manifest file
`<packId>_manifest.json` holds the `pack_info` fields plus `checksum`, `size` and `counts`.

### `split_release` (`import_pipeline/bin/split_release.dart`)

```
dart run import_pipeline:split_release --release <full.sqlite> --out <dir>
     --version <packVersion> [--tiers <tiers.tsv>] [--default-tier full|ext]
```

`tiers.tsv` lists `<lexeme_stable_id>\t<tier>`, where the tier is `core` or `ext`. Step 2
generates this file from frequency lists.

For each language L and tier T, in sorted order:

1. Create the release schema and `pack_info` in a staging file, and `ATTACH` the source
   read-only.
2. Fill `temp.lex` with the lexeme ids of L whose tier is T.
3. Copy rows in Stable_Identifier order:
   - `lexeme`, plus `lexeme_form`, `pronunciation`, `word_sense` and `word_relation` (from
     side) whose lexeme is in `temp.lex`;
   - `translation` whose sense or lexeme is in the pack;
   - `example_sentence` with a sense or lexeme in the pack;
   - `example_link` whose lexeme is in the pack, and each corpus sentence those links point to
     (D3);
   - `example_translation` whose `example_id` is in the pack. The target may be in another
     pack, as a Soft_Reference.
4. Copy the `source_record` rows referenced by any copied row, the `language` rows used, the
   `dataset_release` row, and the reserved and media tables (empty today).
5. Build `lexeme_fts`, `translation_fts`, `definition_fts` and `lemma_trigram` from the pack's
   rows, `optimize` them, then `VACUUM` and compute the SHA-256.
6. Check that every Hard_Reference resolves within the pack or its `depends_on` packs (an `ext`
   pack depends on the `core` pack of its language). On a violation the tool exits non-zero
   with no catalog written.

After all packs are written, the tool writes `catalog.json`:

```json
{"catalogVersion": 1, "sourceRelease": "2026.12.10", "packs": [
  {"packId": "en-core", "version": "2026.12.10", "language": "en", "tier": "core",
   "dependsOn": [], "file": "knowledge_en-core_2026.12.10.sqlite", "size": 0,
   "sha256": "...", "counts": {"lexeme": 0}, "licenses": ["CC-BY-SA-4.0", "CC-BY-2.0-FR", "CC0-1.0"]}]}
```

Packs that end up with no lexemes are not written.

### Runtime (`lexicon_data`, `lexicon_search`, `lexicon_sdk`)

**`KnowledgePackSet`** (`lexicon_data`):
- `open(List<File>)` opens each file read-only and reads `pack_info`, or synthesizes `legacy`.
- It validates the set (unique ids, dependencies present) and exposes `packs` (`PackInfo` in
  core-first order: by language, then core, ext, full), `languages`, a composite
  `RepositorySet` and per-pack `KnowledgeRepositories`.
- Errors are reported as `DatabaseOpenError` with a reason.

**Composite repositories** implement the `lexicon_core` interfaces:

| Method | Composite rule |
|---|---|
| `getById` (all) | First pack that has it, in pack order (ids are unique) |
| `findByLemma`, `findByForm` | Union over packs, deduplicated by id, ordered as the single-DB query (`stable_id`) |
| `getByLexeme`, `getByWordSense`, `getForms`, `getFromLexeme` | From the pack holding the owner; others return empty, so concatenation is enough |
| `ExampleRepository.getByLexeme` | Pack of the lexeme (D3 makes linked sentences local) |
| `ExampleRepository.getTranslations` | Translation ids from any pack holding the example, then each target fetched by id across packs; missing targets are skipped (Soft_References); ordered by stable id |
| `getSourceRecord` | First pack that has it |
| `multiwordLemmas(language)` | Union over the packs of that language |

Each ordering rule is checked against the single-DB implementation by a property test.

**`MultiPackSearchEngine`** (`lexicon_search`) wraps one `KnowledgeSearchEngine` per pack.
- It asks each for `limit` results, then merges by (match tier, exact diacritics, position within
  its pack, pack order), and truncates to `limit` (D9).
- `autocomplete` merges by prefix order.
- With one pack it returns exactly that pack's results.

**SDK:**

```dart
LexiconSdkBuilder.openPacks({required List<File> packs, File? userDatabase,
    bool loadMultiwordHeadwords = true});
// Existing openFiles(knowledgeDatabase: f) == openPacks(packs: [f]).
sdk.packs              // List<PackInfo>
sdk.installedLanguages // Set<LanguageCode>
```

Language strategies and multiword headwords are registered only for `installedLanguages`.

### Catalog and manager (`lexicon_data`, re-exported by the SDK)

```dart
final class PackCatalog { static Result<PackCatalog, LkpError> parse(String json);
  PackPlan plan(List<PackInfo> installed); }
final class PackPlan { List<CatalogEntry> notInstalled, updates; List<String> missingDependencies; }

final class PackManager {
  PackManager({required Directory packDirectory, required UserDatabase userDatabase});
  Future<Result<InstallReport, LkpError>> install(File candidate, CatalogEntry entry);
  Future<Result<OrphanResolution, LkpError>> remove(String packId);
  List<PackInfo> installed();
}
```

**`install`** works as follows:
1. Verify the SHA-256 against `entry.sha256`.
2. Check that the file's `pack_info.pack_id` and version match the entry and its dependencies
   are installed or are being installed.
3. Copy to `<dir>/<packId>.sqlite.tmp`, re-verify, then rename over `<dir>/<packId>.sqlite`.
   This reuses `KnowledgeDatabaseInstaller`'s verify-copy-rename steps through a shared
   helper.
4. Resolve orphans across the whole Pack_Set. A failure at any step leaves the previous file.

**`remove`** refuses while a dependent pack is installed. Otherwise it deletes the file and
resolves orphans across the remaining Pack_Set.

**`OrphanResolver.resolveAcross(user, List<sqlite.Database>, {remap})`** is new. "Exists" now
means exists in any pack. The remap comes from the pack being installed. The existing
`resolve(user, knowledge)` delegates to it with one database. Saved items that come back un-orphan,
as today.

Pack files live in an app-chosen directory, for example `<appData>/packs/`, one file per Pack_Id
with no version in the name. The version is in `pack_info`.

## Correctness properties

Glados with at least 100 runs. Each test carries `// Feature: language-packs, Property LP<n>: <title>`.

| # | Property | Requirements |
|---|---|---|
| LP1 | Lossless: for random fixture releases and random tier assignments, the union of the pack tables (shared rows deduplicated) equals the source tables | 2.3, 1.3, 1.4 |
| LP2 | Determinism: splitting twice gives byte-identical pack files and catalog | 2.4 |
| LP3 | Hard_References resolve within each pack and its dependencies, and each lexeme's language equals its pack's language | 1.3, 1.5, 2.5 |
| LP4 | Equivalence: every repository read over the full Pack_Set equals the read over the unsplit release, for random ids and lemmas | 4.2 |
| LP5 | Partial sets: with a random subset of packs (dependencies respected), every read equals the full read with records of missing packs removed, and no read throws | 4.2, 4.4 |
| LP6 | Search: over the full Pack_Set, exact and prefix result sets equal those of the unsplit release, and exact matches precede non-exact ones | 4.3 |
| LP7 | Orphans: for random install and remove sequences, a saved item is orphaned exactly when its sense is in no installed pack, and is never deleted | 5.4, 5.5 |

## Error handling

| Case | Result |
|---|---|
| Missing dependency, duplicate Pack_Id, or a non-pack file among several files | `DatabaseOpenError` naming the pack |
| Checksum or `pack_info` mismatch on install | `ValidationError`; the previous file is unchanged |
| Remove with dependents | `ValidationError` listing the dependents |
| Malformed catalog | `ValidationError` from `PackCatalog.parse` |
| Splitter reference violation | Exit 65 with the first violations listed; no catalog |

## Testing and trial

- **Unit tests:**
  - `pack_info` round trip and the legacy pack;
  - catalog parse and plan;
  - manager install, update, remove and failure cases;
  - the splitter on a fixture: `full` and `core`/`ext`, an empty tier, and a duplicated
    corpus sentence.
- **Property tests:** LP1 to LP7, over generated fixture releases built with the existing
  stub-adapter pipeline (the `tatoeba_support` helpers), including corpus sentences and
  translations.
- **SDK tests:**
  - `openPacks` with two languages: search, lookup, examples, translations and attribution;
  - a missing target pack hides sentence translations;
  - `openFiles` still works.
- **Widget test:** the Reference_Client opened on a Pack_Set shows the same entry as on one
  file.
- **Trial:**
  - Split `C:\Users\Dienv\lkp-data\release-2026.12.10` into `en-full` and `vi-full`.
  - Record sizes, counts, durations and gzip sizes.
  - Run LP1's check (row counts and id sets per table) on the real files with a small report
    tool. Run a few SDK reads against both the full file and the pack set.

## Documentation

- ADR 0009: Language packs (D1 to D9).
- `docs/data-architecture.md`: the pack model.
- `docs/database-schema.md`: `pack_info` and format 3.
- `docs/sdk-design.md`: `openPacks`, `PackManager` and the catalog.
- `docs/planning/future.md`: FU-4 points to this spec.
- SDK `CHANGELOG.md`.
