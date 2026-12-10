# Data Import Pipeline

`import_pipeline` is a standalone executable (`bin/import.dart`) run with `dart run`, with no Flutter dependency. It depends on `lexicon_core` and `lexicon_data`.

## Stages
```
Source -> Import -> Normalize -> Validate -> Enrich -> Quality Review -> Publish
```

| Stage | Behavior |
|---|---|
| Source | Reads `SourceConfig`. License gate: the source's `SourceLicenseManifest` entry must have a license id and attribution text, otherwise the source is rejected and no records enter the pipeline. |
| Import | `ImportAdapter.read(SourceConfig)` yields a `Stream<RawRecord>`. New adapters are registered in a list passed to the entry point. Stages never change. |
| Normalize | Unicode NFC. Idempotent. |
| Validate | Records go through `lexicon_core` constructors and validators. Violations become `ValidationReportEntry {recordId, violatedConstraint}` and the record is excluded. |
| Enrich | Derives `folded_lemma` and folded translation text, computes Stable_Identifiers. Sets its own `ContentOrigin` and `VerificationStatus`, separate from the ingest stage. |
| Quality Review | Reports counts and anomalies for review before publishing. |
| Publish | Writes a fresh Knowledge_Database file with FTS5 tables, runs `VACUUM`, computes SHA-256, counts rows per entity, writes `release_manifest.json` `{version, checksum, counts}`. |

## Determinism
Stable_Identifiers derive from `(sourceAdapterName, sourceRecordKey)` via a stable hash (UUID v5 with a fixed namespace), not from insertion order or time. Records are sorted by id before writing. Two runs on identical input produce identical content and identifiers. `VACUUM` before checksum removes incidental page-order differences.

## First Dataset_Release
Kaikki/Wiktextract English–Vietnamese only. See [data-sources-and-licensing.md](data-sources-and-licensing.md).

## Failure rules
- Incomplete license or attribution documentation for a source produces no Dataset_Release from that source.
- A failed Publish never overwrites an existing release.

## Large sources: streaming import

The CLI (`bin/import.dart`) runs `StreamingImportPipeline`, which applies the
same stages as `ImportPipeline` without holding the source in memory:

- Records are processed in batches (`--batch-size`, default 20,000) that end
  at a lexeme boundary. Validate keeps only the identifiers of accepted
  lexemes and senses between batches, so later records can reference earlier
  batches.
- Each batch is appended to a staging database without indexes
  (`--staging-dir`, default: system temp; use a fast local disk). Publish
  then sorts the staging tables into Stable_Identifier order with SQLite's
  external sorter, builds the FTS tables, and moves the finished files into
  the output directory. The bytes do not depend on batch size or input
  order (`P/import_pipeline/test/streaming_pipeline_test.dart`).
- Duplicate Stable_Identifiers are resolved while sorting: the first
  occurrence is kept, the others are excluded and reported.
- Every exclusion is written to `validation_report.jsonl` next to the
  release.
- Release history moves to `release_history.sqlite`, which `--previous`
  reads with indexed lookups (a `.json` history is still accepted).

Several sources may use the same adapter. Each needs its own
`options.sourceName`, because Stable_Identifiers derive from the source name.
The Kaikki adapter's options are documented on `KaikkiAdapter.fromOptions`.
The first real release and its build config are in
[releases/2026.12.08.md](releases/2026.12.08.md).

## Corpus sentences and per-record licenses (PM-1)

See [ADR 0008](adr/0008-tatoeba-example-sentences.md) and `.kiro/specs/pm-1-tatoeba/`.

- **Per-record license.** `RawRecord.licenseId` and `RawRecord.attributionText` override the source's license for one record, and only when both are non-blank. When only one is set, the record is excluded at Validate. The source still needs its own license entry to pass the gate.
- **Record types.** `corpusSentence` is a sentence with no headword (`text`, `languageCode`, `corpusOrder`). `sentenceTranslation` (`fromSentenceKey`, `toSentenceKey`) pairs two of them. Streaming batches also end before a `corpusSentence`.
- **Link step.** After records are copied and lexemes merged, `ExampleLinker` does the following:
  - It tokenizes each corpus sentence (`DefaultUnicodeStrategy`) and takes greedy longest matches of up to 6 tokens against the release's lemmas, exact first and then lowercased.
  - It writes `example_link` rows, at most `"sentenceCap"` (default 5) per lexeme and source. Sentences of 4 to 20 tokens come first, then fewer tokens, then lower corpus order.
  - It deletes corpus sentences that received no link, together with their source records and translations.
- **Integrity.** `checkReleaseIntegrity` then fails the build on dangling links or translations, or on an example attached to nothing.
- **Manifest.** It adds `formatVersion`, plus the counts `exampleLink`, `exampleTranslation` and `corpusSentencesDropped`.
- **Tatoeba adapter.** `TatoebaAdapter` (`"adapter": "tatoeba"`) reads the per-language `*_sentences_detailed.tsv`, `eng-vie_links.tsv` and `*_sentences_CC0.tsv` exports. It emits only sentences in an English-Vietnamese pair. See `TatoebaAdapter.fromOptions`.

With `"mergeLexemes": true` in the build config, lexemes that share language,
lemma and part of speech are merged into one entry across sources; see
`StreamingPublisher.mergeLexemes` and `P/import_pipeline/test/lexeme_merge_test.dart`.