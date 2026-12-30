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
  - It writes `example_link` rows, at most `"sentenceCap"` (default 5) per lexeme and source. Sentences of 4 to 20 tokens come first, then those translated into more languages, then fewer tokens, then lower corpus order. A sentence that translates a linked sentence gets one more link above the cap (german-language, ADR 0012).
  - It deletes corpus sentences that received no link, together with their source records and translations.
- **Integrity.** `checkReleaseIntegrity` then fails the build on dangling links or translations, or on an example attached to nothing.
- **Manifest.** It adds `formatVersion`, plus the counts `exampleLink`, `exampleTranslation` and `corpusSentencesDropped`.
- **Tatoeba adapter.** `TatoebaAdapter` (`"adapter": "tatoeba"`) reads the per-language `*_sentences_detailed.tsv`, `eng-vie_links.tsv` and `*_sentences_CC0.tsv` exports. It emits only sentences in an English-Vietnamese pair. See `TatoebaAdapter.fromOptions`.

With `"mergeLexemes": true` in the build config, lexemes that share language,
lemma and part of speech are merged into one entry across sources; see
`StreamingPublisher.mergeLexemes` and `P/import_pipeline/test/lexeme_merge_test.dart`.

## Vocabulary selection

See [ADR 0010](adr/0010-vocabulary-selection.md) and `.kiro/specs/vocabulary-selection/`.

- **Forms and metadata at publish.** The Kaikki adapter turns form-of senses ("ran", form of "run") into `lexeme_form` rows of the target lemma (`FormLinker`). Sense tags and the form-of and proper-noun flags go to `release_metadata.sqlite` next to the release. Source records that no row references are deleted.
- **Form kinds** (`KaikkiAdapter.formKindFor`, [ADR 0019](adr/0019-vietnamese-forms.md)). A form tagged `classifier` is never written (Vietnamese classifiers such as "cái" for "nhà"). For a language without inflection (`uninflectedLanguages`, Vietnamese) only alternative spellings are written, case variants included; reduplications and other tagged words are not forms. `tool/form_kind_report.dart <packs dir>` counts forms by language and kind and fails when such a language has another kind.
- **Selection.** `bin/select_vocabulary.dart --release <file> --config <selection.json> --out <dir>` scores every Word (distinct lemma) of each configured language and writes:
  - `tiers.tsv`, the Tier_Assignment (`<lexeme id>\t<core|ext>`);
  - `selection_<lang>.json`, with tier sizes, the first and last 50 Words of each tier and their Scores, signal counts and Coverage;
  - `selection_sources.json` and `selection_report.md`.
- **Config.** Example: [releases/2026.12.12.selection.json](releases/2026.12.12.selection.json). Per language:
  - `coreSize`, `maxWords`;
  - `frequency` (`wordfreq` or `wordfreq-syllables` with `perSyllablePenalty`), `curated` lists, `corpus` (Tatoeba, with `minCount` and `phraseMinCount`), `translationBonus`;
  - `rules`: `demoteTags`, `demoteBy`, `properNounPenalty`, `capitalizedPenalty`, `demotePartsOfSpeech`, `partOfSpeechPenalty`, `properNounCoreMinScore`.
  Every input needs a `license` and an `attribution`. NC and ND licenses are rejected.
- **Split.** `split_release --tiers tiers.tsv --default-tier none --sources selection_sources.json` writes the packs. Words outside the selection are in no pack, and the selection's sources are listed in each pack manifest. Packs are format 4: an attribution text shared by a whole source is stored once in `source_attribution`.
- **Checks.** `tool/split_check.dart --selection tiers.tsv` compares the packs with the selected part of the release. `tool/size_report.dart` measures each table and index. `tool/word_signals.dart` shows what the selector sees for given Words.

## German (step 4)

See [ADR 0012](adr/0012-german.md) and `.kiro/specs/german-language/`. Build config: [releases/2026.12.14.build.json](releases/2026.12.14.build.json); selection: [releases/2026.12.14.selection.json](releases/2026.12.14.selection.json).

- **Two Wiktionaries.** `kaikki-enwiktionary` also reads `kaikki.org-dictionary-German.jsonl` (English glosses, `entryLanguages` en, vi, de) and imports translations into German. `kaikki-dewiktionary` reads the German Wiktionary's raw data (German definitions, `entryLanguages` de). `mergeLexemes` joins the two Lexemes of a word; both extractions use the same part-of-speech codes.
- **Kaikki options for the German Wiktionary**, both off by default:
  - `splitTranslationLists` splits a translation field that lists several renderings ("call , to call up") on " , " and closes up spaced brackets;
  - `linkBySenseIndex` attaches entry-level translations to the sense with the same `sense_index`.
- **Only configured translation languages.** `targetLanguages` limits imported translations (vi, en, de); the German Wiktionary has about 150 languages for "Haus".
- **Tatoeba German.** `deu` sentences linked to English and Vietnamese ones (`deu-eng_links.tsv`, `deu-vie_links.tsv`).
- **Selection.** German uses wordfreq `large_de`, the Deutsch im Blick deck (`column` 3, with `listSeparator`, `stripPrefixes` der/die/das and `cleanup` for cells such as "der Student, die Studentin"), Tatoeba counts and a translation bonus from English. `capitalizedPenalty` is 0, since German nouns are capitalized.
- **Stable translation ids when a language is added.** `translationIndexLanguages` (Kaikki option) keeps the old numbering for the listed languages; other languages get their own counter (`<lexeme>#tde0`).
- **Sentence ranking and kept translations.** The linker ranks a Word's sentences by preferred length, then by the number of languages they are translated into, then by length and corpus order. After the capped links, a sentence that translates a linked sentence gets one link to its least linked candidate Word, so linked sentences keep their translations (`keptTranslations` in `LinkStats`).
- **Checks.** `tool/compare_packs.dart <old> <new>` counts removed and added rows per table between two packs, with the languages of added translations and sentences. `tool/publish_probe.dart <release>` times the publish step's queries on a finished release, and the import CLI prints the duration of each publish step.

## Chinese (step 4)

See [ADR 0013](adr/0013-chinese.md) and `.kiro/specs/chinese-language/`. Build config: [releases/2026.12.16.build.json](releases/2026.12.16.build.json); selection: [releases/2026.12.16.selection.json](releases/2026.12.16.selection.json).

- **Three sources.** `kaikki-enwiktionary` also reads `kaikki.org-dictionary-Chinese.jsonl` (English glosses); `kaikki-zhwiktionary` reads the Chinese Wiktionary's raw data (Chinese definitions, `entryLanguages` zh); the `cedict` adapter reads `cedict_1_0_ts_utf-8_mdbg.txt.gz` (lines `Traditional Simplified [pin1 yin1] /gloss/gloss/`, part of speech `unknown`, malformed lines counted and skipped).
- **Chinese entries of Kaikki.** The lemma is the entry's Simplified form (from `forms` tagged `Simplified-Chinese`), the Traditional spelling a `traditional` form and the Mandarin pinyin (`sounds[].zh_pron` tagged Pinyin) a `romanization` form. `soft-redirect` entries are skipped. Translations into Chinese are kept only for Mandarin in Simplified script; only Mandarin IPA is kept.
- **Merge key.** For `zh`, Lexemes with the same Simplified lemma and toneless pinyin are one Word (`mergedChineseLexemeId`); an entry without pinyin joins the only Word with its lemma. Other languages keep the lemma and part-of-speech key.
- **Segmentation.** `"segmentation": {"zh": "<wordfreq file>"}` in the build config makes the example linker split Chinese sentences with `ChineseSegmenter` (most probable path over the release's lemmas and Traditional forms). The selection option `"segmentation": true` does the same for corpus counts and Coverage, and writes `word_frequencies.tsv` (language, Word or Traditional spelling, Zipf).
- **Tatoeba Mandarin.** `cmn` sentences linked to English, Vietnamese and German ones (`cmn-eng_links.tsv`, `cmn-vie_links.tsv`, `cmn-deu_links.tsv`). Many are in Traditional script; they link through the Traditional forms.
- **Split.** `split_release --frequencies word_frequencies.tsv` writes pack format 5: each Chinese pack gets a `word_frequency` table with its lemmas and Traditional spellings, used by the segmenter at read time.
- **Checks.** `lexicon_sdk/tool/chinese_spot_check.dart <packs>` prints segmentations, lookups by Simplified and Traditional spelling with character parts, searches and latency.