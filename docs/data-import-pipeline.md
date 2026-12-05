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
