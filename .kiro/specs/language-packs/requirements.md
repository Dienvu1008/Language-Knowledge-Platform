# Requirements Document: Language packs

## Introduction

A Dataset_Release is published today as one Knowledge_Database file. Release 2026.12.10 is
3.97 GB for two languages. The product plan needs these instead:
- releases with several languages (for example English-Vietnamese-German or
  English-Vietnamese-Chinese-Korean);
- up to about 100,000 words per language in two tiers (core and extended);
- illustrations later.

Users should install only the languages and tiers they need. The user decided on 2026-12-10 to
use installable **language packs** rather than fixed profiles.

This feature is step 1 of the plan the user approved on 2026-12-10:
1. pack format and SDK support for several packs;
2. vocabulary selection and size reduction;
3. a private user dictionary;
4. new languages;
5. a media pack.

This feature delivers:
- the pack format;
- a tool that splits a full release into packs;
- a pack catalog;
- SDK support for opening, querying, installing, updating and removing several packs.

Vocabulary selection (which words are "core"), new languages and media are later features. This
feature only provides the mechanism they plug into.

Release 2026.12.10 (built, not published) is the source for the first trial split.

"Platform Requirement N" refers to `.kiro/specs/language-knowledge-platform/requirements.md`.

Out of scope:
- Choosing core vocabulary (step 2).
- Deduplicating attribution text (step 2).
- Downloading packs over the network. The app downloads packs; the SDK verifies and installs
  local files (Platform Requirement 20.8, no backend dependency).
- New languages, media packs, and the user dictionary.

## Glossary

- **Pack**: One Knowledge_Database file holding the records of one language and one tier, with
  a self-description and a manifest.
- **Pack_Id**: The identifier of a pack, `<language>-<tier>` (for example `en-core`,
  `vi-ext`).
- **Tier**: A named partition of a language's lexemes. This feature defines `core` and `ext`;
  `ext` depends on `core`. A single-tier pack uses `full`.
- **Tier_Assignment**: The input that maps lexemes to tiers. Lexemes not listed go to a default
  tier.
- **Pack_Catalog**: A JSON file listing the available packs, their versions, files, checksums,
  sizes, languages and dependencies.
- **Pack_Set**: The packs installed together in one app.
- **Soft_Reference**: A reference from a record in one pack to a record in a pack of another
  language. It resolves only when that pack is installed.
- **Hard_Reference**: A reference to a record in the same pack or in a pack the referencing
  pack depends on. It must always resolve.

## Requirements

### Requirement 1: Pack format

**User Story:** As an app developer, I want each pack to describe itself, so that the SDK can
check what it opens and what it needs.

#### Acceptance Criteria

1. A pack SHALL be a Knowledge_Database file with the existing schema plus a `pack_info` table
   holding its Pack_Id, pack version, language, tier, dependencies (Pack_Ids), source release
   version and format version.
2. THE Knowledge_Database format version SHALL become 3, adding only `pack_info`, and the
   SQLite `user_version` SHALL stay 1 (as decided in PM-1 D5).
3. Every lexeme in a pack SHALL have that pack's language, and every lexeme of the source
   release SHALL be in exactly one pack.
4. Every sense, form, pronunciation, translation, relation, example and example link SHALL be
   in the pack of the lexeme (or sense) it belongs to. A corpus sentence SHALL be in every pack
   that holds a link to it, as an identical copy. Its sentence translations SHALL be in each of
   those packs. Every source record SHALL be in each pack that holds a record pointing at it.
5. A pack SHALL contain only Hard_References to its own records or to packs it depends on.
   References to records of another language (sentence translations, links between languages)
   SHALL be Soft_References.
6. Each pack SHALL have its own FTS and trigram tables built from its own rows. It SHALL also
   have a manifest file with the Pack_Id, version, checksum, size, counts and dependencies.

### Requirement 2: Pack splitter

**User Story:** As a data maintainer, I want to build once and split into packs, so that all
packs share Stable_Identifiers and stay consistent.

#### Acceptance Criteria

1. THE Import_Pipeline SHALL provide a `split_release` CLI. Its inputs are a full release file,
   an optional Tier_Assignment, a default tier, and a pack version. Its outputs are one pack
   file and manifest per (language, tier), plus a Pack_Catalog.
2. WITHOUT a Tier_Assignment, THE splitter SHALL produce one `<language>-full` pack per
   language.
3. THE split SHALL be lossless: for every table, the union of the rows of all packs (with
   duplicates of shared source records removed) SHALL equal the source release's rows.
4. THE splitter SHALL be deterministic: the same inputs SHALL give byte-identical pack files.
5. THE splitter SHALL check each pack's Hard_References and fail, writing no catalog, when any
   of them does not resolve within the pack and its dependencies.
6. THE splitter SHALL run on the 2026.12.10 release (3.97 GB) with memory bounded independently
   of the release size, as the streaming import does.

### Requirement 3: Pack catalog

**User Story:** As an app developer, I want one catalog listing every pack, so that my app can
show what can be installed and what is out of date.

#### Acceptance Criteria

1. THE Pack_Catalog SHALL list, per pack:
   - Pack_Id, version, language, tier and dependencies;
   - file name and size;
   - SHA-256 of the database file;
   - per-entity counts;
   - license identifiers present.
2. THE SDK SHALL parse a Pack_Catalog and report malformed input as a `ValidationError`.
3. GIVEN a catalog and the installed Pack_Set, THE SDK SHALL compute which packs are not
   installed, which have a newer version, and which installed packs depend on missing packs.

### Requirement 4: Querying a Pack_Set

**User Story:** As a learner, I want search, lookup, examples and learning to work the same
whether my data comes from one file or several packs.

#### Acceptance Criteria

1. THE `LexiconSdkBuilder` SHALL open a Pack_Set from a list of pack files. The existing
   `openFiles(knowledgeDatabase: ...)` SHALL keep working with one file.
2. THE repositories SHALL resolve every lookup across all installed packs. Every repository read
   over the full Pack_Set SHALL return the same records, in the same order, as over the unsplit
   release. With a partial Pack_Set it SHALL return the same records minus those of packs that
   are not installed.
3. THE search engine SHALL query every installed pack and merge results with the existing
   ranking rules: exact first, exact diacritics before folded, then score. Over the full
   Pack_Set, exact and prefix matches SHALL be the same set as on the unsplit release. Scores
   are computed per pack, so the order of score-ranked matches may differ.
4. A Soft_Reference whose pack is not installed SHALL be left out of results without an error.
5. THE SDK SHALL register a language's tokenizer and multiword headwords only for installed
   languages, and SHALL report the installed languages and Pack_Ids.
6. Opening a Pack_Set SHALL fail with `DatabaseOpenError` when a pack's dependency is missing,
   when two packs share a Pack_Id, or when a file is not a pack (except a single legacy release
   file, which opens as one pack).

### Requirement 5: Install, update and remove

**User Story:** As a learner, I want to add a language, update one, or remove one without losing
my saved words.

#### Acceptance Criteria

1. THE SDK SHALL install or update one pack from a local file. It SHALL verify the SHA-256
   against the catalog and the `pack_info` against the expected Pack_Id, and swap the file
   atomically, as `KnowledgeDatabaseInstaller` does.
2. A failed install SHALL leave the previous pack file and the Pack_Set unchanged.
3. Removing a pack SHALL be refused while another installed pack depends on it.
4. After an install, update or removal, saved vocabulary SHALL be resolved against the whole
   Pack_Set:
   - an item whose sense exists in any installed pack stays;
   - an item re-pointed by an `id_remap` of the updated pack is re-pointed;
   - otherwise the item is orphaned with its snapshot kept (Platform Requirements 3.8-3.10).
5. Installing a pack again after its removal SHALL un-orphan the items it resolves.

### Requirement 6: Compatibility

**User Story:** As a maintainer, I want existing release files and code to keep working.

#### Acceptance Criteria

1. Format 1 and 2 releases (one file) SHALL open as a Pack_Set of one pack with the existing
   behavior.
2. THE existing SDK, repository and installer tests SHALL pass unchanged.
3. THE changes SHALL be additive to the SDK API (a MINOR change under `docs/sdk-design.md`).

### Requirement 7: Verification, trial and documentation

**User Story:** As a maintainer, I want evidence that splitting changes nothing for users.

#### Acceptance Criteria

1. THE test suite SHALL include these property tests, each with at least 100 runs:
   - lossless split and determinism;
   - Hard_References resolving;
   - Pack_Set queries equal to queries on the unsplit release;
   - orphan resolution across a Pack_Set over random install and remove sequences.
2. THE 2026.12.10 release SHALL be split into `en-full` and `vi-full` as a trial. The trial
   SHALL report sizes, counts and the time per pack, and SHALL check the lossless property on
   the real data.
3. An ADR and updates to `docs/data-architecture.md`, `docs/sdk-design.md` and
   `docs/database-schema.md` SHALL describe the pack model.
4. `docs/implementation-status.md` SHALL record the evidence and a CI run link.
