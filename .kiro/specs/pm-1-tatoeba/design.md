# Design Document: PM-1 Tatoeba example sentences

## Overview

The Tatoeba adapter emits two new pipeline record types:
- `corpusSentence`: a sentence with no lexeme reference.
- `sentenceTranslation`: a link between two corpus sentences.

Records can carry their own license and attribution. Both publishers stage corpus sentences
like ordinary example sentences with no links. After all records are in the release database,
one shared `ExampleLinker` does three things:
- tokenizes each corpus sentence and links it to the final lexemes of its language;
- keeps at most `sentenceCap` links per lexeme and source;
- deletes the corpus sentences, translations and source records left without links.

Two tables store the links and the translations. Repositories, the SDK and the
Reference_Client read them, and they detect the tables so that format 1 releases keep working.

```mermaid
flowchart LR
  T[TatoebaAdapter] -->|corpusSentence, sentenceTranslation\nwith per-record license| S[Normalize, Validate, Enrich]
  K[KaikkiAdapter x2] --> S
  S --> P[Publisher: staging, copy, merge lexemes]
  P --> L[ExampleLinker\nlongest match, cap, drop unlinked]
  L --> F[FTS, counts, manifest formatVersion 2]
```

## Decisions

These refine T1 to T6, which the user approved.

| # | Question | Decision | Why |
|---|---|---|---|
| D1 | Where linking runs | In a shared `ExampleLinker` that both publishers call on the release database after records are copied and lexemes merged. It runs before the FTS tables and counts are built. | This is the first point at which final (merged) lexeme ids exist. The stage order stays the same (Platform Requirement 20.4). |
| D2 | Tokenizer | `DefaultUnicodeStrategy` from `lexicon_core` (word runs, with inner apostrophes and hyphens), plus the linker's own greedy longest match over n-grams of up to 6 tokens joined by single spaces. | The layering rules forbid `import_pipeline -> lexicon_interactive_text`. Longest match over the lemma set gives Vietnamese multi-syllable words, so the language strategies are not needed. |
| D3 | Case | Look up an exact lemma first. If there is none, look up lexemes whose lemma equals the token text after Dart `toLowerCase()`, using a temporary table built in Dart. | SQLite `lower()` handles only ASCII and would miss "Đ". Folded lemmas drop Vietnamese tones (ma, má, mà), so they would link wrong words. |
| D4 | Cap and order | Candidates for one (lexeme, source) pair are ranked by: token count in [4, 20] before others, then token count, then `corpusOrder` (the Tatoeba id), then example id. The top `sentenceCap` are kept (default 5, build config `"sentenceCap"`). Each kept link stores its rank. | Deterministic, prefers sentences of useful length and older (more reviewed) sentences, and gives a stable display order. |
| D5 | Format version vs Drift version | Drift `schemaVersion` and the file's `user_version` stay 1. A new `KnowledgeDatabase.formatVersion = 2` goes into the manifest as `formatVersion`. Readers detect `example_link` and `example_translation` through `sqlite_master`. | A Drift version bump would make every older SDK fail on the new file, and the new SDK fail on 2026.12.08, because Drift would try to migrate a read-only file. The tables are additive. |
| D6 | Per-record license | Optional `RawRecord.licenseId` and `attributionText`. `attachProvenance` uses them when both are non-blank. When only one is set, the record is excluded at Validate. On override, `attachProvenance` also writes the `_licenseId` and `_attributionText` fields, so the content fingerprint sees them. | Keeps the source-level gate. A contributor change shows in update history, and records without an override keep identical fingerprints, so nothing changes for 2026.12.08 data. |
| D7 | Where Tatoeba ids live | Field `corpusOrder` (int) on `corpusSentence`, staged in `s_corpus(stable_id, corpus_order)` (streaming) or kept in memory (in-memory publisher), and passed to the linker as a temp table `temp.corpus(example_id, corpus_order)`. | The linker needs it to rank, and the release table needs no extra column. |
| D8 | Domain view of a linked sentence | `ExampleRepository.getByLexeme(x)` returns linked sentences as `ExampleSentence(lexemeId: x, wordSenseId: null)`. | The `ExampleSentence` invariant (sense or lexeme set) holds with no `lexicon_core` entity change. |
| D9 | Which pairs | Links from `eng-vie_links.tsv` in both directions. A sentence in several pairs is emitted once, and each ordered pair gives one `sentenceTranslation`. | T5. The `vie-eng` file is the same set reversed and is not needed. |

## Components

### `RawRecord` and `attachProvenance` (`model.dart`, `pipeline.dart`)

```dart
final class RawRecord {
  const RawRecord({..., this.licenseId, this.attributionText});
  final String? licenseId;        // NEW, per-record override
  final String? attributionText;  // NEW
}
```

`attachProvenance` keeps the source-level `license` unless both overrides are non-blank. When
it applies them, it also adds `_licenseId` and `_attributionText` to `fields`. When only one is
set, it adds `_licenseOverrideInvalid: true`, and Validate excludes the record with the
constraint `license override needs both licenseId and attributionText`.

### Record types (`record_schema.dart`, `stages.dart`)

```dart
EntityTypes.corpusSentence = 'corpusSentence';        // fields: text, languageCode, corpusOrder
EntityTypes.sentenceTranslation = 'sentenceTranslation'; // fields: fromSentenceKey, toSentenceKey
referenceFields += {'fromSentenceKey': corpusSentence, 'toSentenceKey': corpusSentence};
```

- `buildEntity` for `corpusSentence` checks that the text is non-empty after trimming, that the
  language is a well-formed BCP 47 tag, and that `corpusOrder` is a non-negative int. It
  returns a pipeline-only `CorpusSentence` value.
- `buildEntity` for `sentenceTranslation` checks that both references exist and differ.
- `ValidationState` also accepts `corpusSentence` ids as reference targets.
- Enrich resolves both keys to `fromSentenceId` and `toSentenceId`.
- Corpus sentences are counted as `exampleSentence`, and translations as `exampleTranslation`.

The streaming pipeline flushes a batch before a `lexeme` or a `corpusSentence` once the batch
is full. The adapter emits every sentence before any translation, so every reference target is
already accepted when Validate sees the translation.

### `TatoebaAdapter` (`adapters/tatoeba_adapter.dart`)

Options in the build config:

```json
{"adapter": "tatoeba", "datasetVersion": "tatoeba-2026-12-05", "languageCode": "en",
 "options": {"sentences": ["<data>/eng_sentences_detailed.tsv", "<data>/vie_sentences_detailed.tsv"],
             "links": ["<data>/eng-vie_links.tsv"], "cc0": ["<data>/eng_sentences_CC0.tsv"],
             "languages": {"eng": "en", "vie": "vi"}},
 "license": {"licenseId": "CC-BY-2.0-FR",
             "attributionText": "Sentences from Tatoeba (https://tatoeba.org), CC BY 2.0 FR."}}
```

1. Read the links. Keep pairs whose ends are in different mapped languages.
2. Read the sentence files. Keep sentences that occur in a kept pair, and skip `\N` or empty
   text.
3. Read the CC0 id set.
4. Emit `corpusSentence` records in ascending id order:
   - key `s/<id>`
   - language `en` or `vi`
   - `corpusOrder` is the id
   - CC0 sentences get license `CC0-1.0` and the attribution `Tatoeba sentence #<id>
     (https://tatoeba.org/sentences/show/<id>), CC0 1.0.`
   - other sentences get license `CC-BY-2.0-FR` and the attribution `Tatoeba sentence #<id> by
     <username> (https://tatoeba.org/sentences/show/<id>), CC BY 2.0 FR.`
   - when the username is `\N` or empty, the attribution names "Tatoeba contributors".
5. Emit `sentenceTranslation` records for each kept ordered pair whose two sentences were
   emitted, sorted by (from, to), with key `t/<from>/<to>`.

All files are read fully. The English sentence file (about 1.9M lines, ~120 MB) is filtered
while reading, so memory holds only paired sentences.

### Release tables (`knowledge_schema.drift`)

```sql
CREATE TABLE example_link (
    example_id TEXT NOT NULL REFERENCES example_sentence (stable_id),
    lexeme_id TEXT NOT NULL REFERENCES lexeme (stable_id),
    rank INTEGER NOT NULL,
    PRIMARY KEY (lexeme_id, example_id)
) WITHOUT ROWID;
CREATE INDEX idx_example_link_example ON example_link (example_id);

CREATE TABLE example_translation (
    example_id TEXT NOT NULL REFERENCES example_sentence (stable_id),
    translation_example_id TEXT NOT NULL REFERENCES example_sentence (stable_id),
    PRIMARY KEY (example_id, translation_example_id)
) WITHOUT ROWID;
```

`KnowledgeDatabase.formatVersion = 2`. `schemaVersion` (Drift, `user_version`) stays 1.

### `ExampleLinker` (`example_linker.dart`)

```dart
final class ExampleLinker {
  ExampleLinker({this.sentenceCap = 5, this.maxNgram = 6});
  LinkStats run(sqlite.Database db); // db: release schema with records copied; temp.corpus filled
}
```

1. Create `temp.lexeme_ci(language_code, lemma_lc, stable_id)`, filled in Dart from
   `main.lexeme`, with an index on (language_code, lemma_lc).
2. For each row of `temp.corpus` joined to `example_sentence`, in example id order:
   - Tokenize the sentence.
   - From each position, try n = 6..1. An n-gram matches when `lexeme` has (language, lemma)
     equal to the n-gram text, or, when none does, `lexeme_ci` has the lowercased text. On a
     match, record every matched lexeme with (source name, token count, corpus order, example
     id) and skip n tokens.
   - Write the candidates to `temp.candidate`.
3. Insert into `example_link` the rows with `row_number() OVER (PARTITION BY lexeme_id,
   source_name ORDER BY (tokens BETWEEN 4 AND 20) DESC, tokens, corpus_order, example_id) <=
   sentenceCap`. The `rank` is that row number. A lexeme with several sources ranks them by
   source name.
4. Delete corpus examples that have no `example_link` row, then their source records, then
   `example_translation` rows whose ends are not both present.
5. Return `LinkStats(linked, dropped, links, translations)`. The manifest gains the counts
   `exampleLink`, `exampleTranslation` and `corpusSentencesDropped`.

Runtime estimate: about 60k sentences × 15 tokens × 6 n-gram lengths gives roughly 5M
indexed point lookups, which takes a few minutes. Building `lexeme_ci` reads 1.56M lexemes
once.

### Publishers

**Streaming (`streaming.dart`):**
- New staging tables `s_corpus` and `s_example_translation`.
- `add` writes corpus sentences to `s_example_sentence` with null links and to `s_corpus`.
- `_copyRecords` copies `s_example_translation` and fills `temp.corpus`.
- `finish` calls the linker before the FTS tables are built.

**In-memory (`publish.dart`):** does the same with in-memory lists, so fixture tests and the
`ImportPipeline` path behave identically. Both paths share the linker.

**Integrity:** a new `checkReleaseIntegrity(db)` runs after linking in both publishers and
throws on any of these:
- a dangling reference in `example_link` or `example_translation`;
- an example with no sense, no lexeme and no link.

### Reading (`lexicon_data`, `lexicon_core`, `lexicon_sdk`, `reference_client`)

**`lexicon_core`:**
- `ExampleRepository.getTranslations(StableId exampleId)` (new). Implementers outside the repo
  must add it, which is a MINOR change under pre-1.0 rule 2.

**`lexicon_data`:**
- `getByLexeme(x)` returns the existing rows (`lexeme_id = x`, ordered by stable id), followed
  by linked rows ordered by `rank`.
- `getTranslations` returns the paired sentences ordered by stable id.
- Table presence is checked once per database open. On format 1, `getTranslations` returns
  `[]` and `getByLexeme` returns the old result.

**`lexicon_sdk`:**
- `getExamplesOfLexeme(StableId)` and `getTranslationsOfExample(StableId)` return `Result`
  values.
- Attribution already works per record through `attributionForSourceRecord`.

**`reference_client`:**
- The lexeme detail screen gains an "Examples" section listing lexeme examples with no sense
  link.
- Each sentence is tappable text, followed by its translations (also tappable, in their own
  language) and an attribution line built from `attributionForSourceRecord`.

## Correctness properties

The tests use `package:glados` with at least 100 runs. Comment format:
`// Feature: pm-1-tatoeba, Property T<n>: <title>`.

| # | Property | Requirements |
|---|---|---|
| T1 | The linker output (links, ranks, dropped set) is identical for any input order and any batch size | 3.7 |
| T2 | No lexeme has more than `sentenceCap` links from one source, and kept links are exactly the top ranked candidates | 3.5 |
| T3 | Longest match: when an n-gram and one of its sub-sequences are both lemmas, only the longer one is linked, and every link's lemma occurs in the sentence as a token sequence | 3.2 |
| T4 | Exact lemma before case-folded: a case-folded link exists only when no exact lemma matches that n-gram | 3.3 |
| T5 | After linking, every example has a sense, a lexeme or a link, and every link and translation row refers to existing rows | 3.6, 4.2, 5.6 |
| T6 | Override rule: a record gets its own license and attribution exactly when both are non-blank, is excluded when only one is set, and otherwise has the source's values; records without an override have the same fingerprint as before | 2.1, 2.3, 2.6, 2.7 |
| T7 | The adapter's output is the same for any line order of its input files, and every emitted sentence is in a kept pair | 1.3, 1.7 |

## Error handling

| Case | Result |
|---|---|
| Malformed line (wrong field count, non-numeric id) | The adapter throws `FormatException` with the file and line number, and the CLI exits 65 as for other adapters |
| Unknown language code in the files | The sentence is skipped (only mapped languages are kept) |
| A missing or blank source license block | The source is rejected by the gate and contributes no records (Platform Requirement 4.13) |
| A broken half-override | The record is excluded and reported |
| A broken integrity check | Publish throws `StateError`, no release files are moved into the output directory, and the CLI exits non-zero |
| Format 1 database | New reads return format 1 results |

## Testing

- **Adapter unit tests:** parsing, language mapping, `\N` usernames, CC0 detection, ordering,
  and a malformed line.
- **Fixture import:** a fixture of about 30 sentences and 20 links, combined with a small Kaikki
  fixture with `mergeLexemes`, through both the streaming and in-memory pipelines. It checks:
  - counts, links, ranks and translations;
  - per-sentence licenses and attributions;
  - the dropped sentences;
  - `formatVersion` 2;
  - the same `example_link` and `example_translation` rows from both publishers.
- **License gate test:** a Tatoeba source without a license block is rejected.
- **Property tests:** T1 to T7.
- **Repository tests:** on a format 1 database (no new tables) and a format 2 database.
- **SDK test:** `getExamplesOfLexeme` and `getTranslationsOfExample` with attribution.
- **Widget test:** the Examples section shows the sentence, its translation and its attribution.
- **Regression:** all existing tests pass. For a Kaikki-only build, the bytes differ from before
  only by the two new empty tables and the manifest's `formatVersion` field.

## Release build

1. Inputs are downloaded to `C:\Users\Dienv\lkp-data` (outside the repository):
   - the Kaikki English, Vietnamese and viwiktionary dumps (extracts of 2026-10-30 and
     2026-11-03, the same as 2026.12.08);
   - the Tatoeba exports of 2026-12-05.
2. Add `docs/releases/<version>.build.json`, which is the 2026.12.08 config plus the Tatoeba
   source and `"sentenceCap": 5`.
3. Build with `--previous` on the 2026.12.08 `release_history` file, if it is available from the
   GitHub release, so that update history is continuous.
4. Write `docs/releases/<version>.md` with counts, export dates, linked and dropped sentence
   numbers, and the CC BY-SA / CC BY 2.0 FR / CC0 attribution text.
5. Publishing the GitHub release waits for the user's approval of the notes (Requirement 7.4).

## Documentation

- ADR 0008: Tatoeba integration (D1 to D9).
- `docs/data-sources-and-licensing.md`: per-sentence attribution, CC0 handling, and the
  compatibility note.
- `docs/data-import-pipeline.md`: record overrides, the new record types and the linker.
- `docs/database-schema.md`: the new tables and the format version.
- `docs/planning/post-mvp.md`: a link to this spec.
- The SDK `CHANGELOG.md`.
