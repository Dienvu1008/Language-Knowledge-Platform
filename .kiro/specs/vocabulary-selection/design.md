# Design Document: Vocabulary selection and size reduction

Status: approved by the user (D1 to D10), 2026-12-11.

## Overview

```mermaid
flowchart LR
  K[Kaikki dumps] --> I[import + FormLinker]
  T[Tatoeba] --> I
  I --> R[full release\n+ release_metadata.sqlite]
  W[wordfreq cBpack] & L[NGSL, NAWL, TSL, BSL] & C[Selection_Config] --> S[select_vocabulary]
  R --> S
  S --> TA[tiers.tsv + selection report]
  R & TA --> SP[split_release\n--default-tier none]
  SP --> P[en-core, en-ext, vi-core, vi-ext]
```

The import learns two things it drops today: Wiktionary sense tags and "form of" links. Form links
become `lexeme_form` rows of the target lemma. Tags go to a metadata file next to the release, used
only at build time. A new `select_vocabulary` tool scores every Word, assigns tiers and writes the
Tier_Assignment. The splitter gains the tier `none`.

## Decisions

| # | Question | Options | Proposal | Why |
|---|---|---|---|---|
| D1 | What happens to form-of entries ("houses", "ran") | (a) keep them as lexemes in the full release, add their text as forms of the lemma, and never select them; (b) delete them from the release at publish | **(a)** | The full release stays complete and reversible. Packs lose them anyway because they are never selected. Lookup of "ran" works through the form. |
| D2 | Where sense tags and flags live | (a) a side file `release_metadata.sqlite` written by publish, never shipped; (b) new columns or tables in the Knowledge_Database | **(a)** | Tags are only needed to select. The release format stays 3 and packs carry nothing extra. |
| D3 | English Score | (a) wordfreq `large_en` Zipf of the lemma, with Curated_Lists forced into core; (b) corpus counts only | **(a)** | wordfreq combines several genres (subtitles, Wikipedia, books, web). Data CC BY-SA 4.0, the same license as the release. |
| D4 | Vietnamese Score (wordfreq counts syllables, not words like "xe đạp") | (a) combine: Tatoeba counts of the Word through our longest-match tokenizer, a bonus when the Word translates a selected English core Word, and the lowest wordfreq Zipf of its syllables minus a per-syllable penalty; (b) count a Vietnamese Wikipedia dump with our tokenizer | **(a) now, (b) later if the report shows weak results** | (a) uses data we already have. (b) needs a 1.5 GB dump and a wikitext stripper. The report shows which signal scored each Word. |
| D5 | Multiword English Words ("look up") | Score = the lower of (Tatoeba count Zipf) and (lowest component Zipf − 1) | as stated | wordfreq has no phrases; corpus counts give phrases a real signal, the component bound keeps rare phrases low. |
| D6 | Words beyond `maxWords` | (a) tier `none`, not shipped; (b) a third tier `rare` | **(a)** | Matches the 100,000 cap. A `rare` tier can be added later with no format change. |
| D7 | English Curated_Lists | (a) NGSL 1.2, NAWL, TSL and BSL headwords (about 6,700 Words); (b) NGSL only | **(a)** | General, academic, TOEIC and business English all belong in core. All four are CC BY-SA 4.0 by the NGSL Project. |
| D8 | Corpus used for counts and for Coverage | Tatoeba sentences split by id: even ids count, odd ids measure Coverage | as stated | Measuring Coverage on the sentences that produced the counts would overstate it. |
| D9 | Attribution text (about 150 bytes per source record) | (a) measure after selection; store once per source only if source records exceed 25% of an English pack (format 4); (b) do it now | **(a)** | Selection removes over 90% of English lexemes, so the gain may be small. Format 4 changes readers; only do it if the numbers justify it. |
| D10 | Search over packs | Pass each engine's languages to `MultiPackSearchEngine`; skip packs without the source language | as stated | All results of a search with a source language come from lexemes of that language, which live in that language's packs. |

## Components

### Import (`import_pipeline`)

**Kaikki adapter**:
- Each sense record gains `tags` (Wiktionary sense tags) and, when present, `formOf`: a list of
  target lemmas from `form_of` and `alt_of`.
- Each entry gains `forms`, from its `forms` list, minus forms tagged `table-tags`, `inflection-template`,
  `romanization` or equal to the lemma.
- Each lexeme gains `formOfOnly` (every sense has `form-of` or `alt-of`) and `properNoun`
  (pos `name`).
- These fields are pipeline-only: they are part of the record fingerprint but not written to
  the release tables.

**FormLinker** runs in both publishers after lexeme merge, next to `ExampleLinker` (the same place
PM-1 D1 chose):
- For every `forms` item it writes `lexeme_form(stable_id, lexeme_id, form_text, kind)` on its own
  lexeme.
- For every form-of sense it finds the lexemes with that lemma in the same language (exact match,
  then Dart lowercase) and writes the entry's lemma as a form of each of them.
- Forms are deduplicated per (lexeme, form text) and never equal the lemma.
- Kinds: `plural`; `comparative`; `superlative`; `alternativeSpelling` for `alt-of`, `alternative`
  and `misspelling`; `inflection` otherwise.
- `stable_id` is derived from lexeme id and form text, so it is stable across builds.
- The forms are then used by `ExampleLinker`: a token that equals a form links its sentence to the
  form's lexemes. Exact lemma matches still come first.

**Metadata**: publish writes `release_metadata.sqlite` beside the release:
`lexeme_meta(lexeme_id PK, form_of_only, proper_noun, tags JSON)`. The `tags` value is the union of
the lexeme's sense tags.

**Unreferenced source records**: after linking, publish deletes `source_record` rows that no row
references.

### Selector (`import_pipeline/bin/select_vocabulary.dart`)

```
dart run import_pipeline:select_vocabulary --release <full.sqlite> --metadata <release_metadata.sqlite>
     --config <selection.json> --out <dir>
```

Selection_Config:

```json
{"languages": {
  "en": {"coreSize": 20000, "maxWords": 100000,
    "frequency": [{"type": "wordfreq", "file": "large_en.msgpack.gz",
                   "license": "CC-BY-SA-4.0", "attribution": "wordfreq by Robyn Speer..."}],
    "curated": [{"file": "NGSL_1.2.csv", "column": 0, "license": "CC-BY-SA-4.0", "attribution": "..."}],
    "corpus": {"tatoeba": "sentences.tsv", "license": "CC-BY-2.0-FR"},
    "rules": {"demoteTags": ["obsolete", "archaic", "rare", "dated", "misspelling"],
              "demoteBy": 1.5, "properNounPenalty": 1.0, "capitalizedPenalty": 1.0}},
  "vi": {"coreSize": 20000, "maxWords": 100000,
    "frequency": [{"type": "wordfreq-syllables", "file": "small_vi.msgpack.gz", "perSyllablePenalty": 0.5}],
    "translationBonus": {"from": "en", "tier": "core", "bonus": 1.0},
    "corpus": {"tatoeba": "sentences.tsv"}}}}
```

Steps per language:
1. Read Words: distinct lemmas of the language, with lexeme ids and `lexeme_meta`. Drop
   `formOfOnly` lexemes (tier `none`).
2. Compute each signal on the Zipf scale (log10 of occurrences per billion words):
   - **wordfreq**: read the cBpack file with a small msgpack reader (no new dependency). The Zipf
     value is (centibels + 900) / 100. Words are looked up in lowercase, as wordfreq stores them.
   - **wordfreq-syllables**: the lowest syllable Zipf minus `perSyllablePenalty` for each syllable
     after the first.
   - **corpus**: Tatoeba sentences with even ids, tokenized with `DefaultUnicodeStrategy` and
     matched by longest match against the language's lemmas and forms (the PM-1 linker's matcher).
     Counts are converted to Zipf with the corpus token count.
   - **translationBonus**: added when a translation of a selected `from` Word in `tier` has this
     Word as its folded target text.
3. Score = the highest available signal, plus bonuses, minus the rule penalties. D5 applies to
   multiword Words. Words with no signal get Score 0 and stay in rank order by code point.
4. Place the Curated_List Words in core first (in list order), then fill core and ext by Score.
   The rest goes to `none`.
5. Write `tiers.tsv`, which lists every selected lexeme id with its tier. Unlisted lexemes use
   the default tier `none`.

The report (`selection_<lang>.json` and a Markdown summary) holds the counts, the signal used per
Word, the first and last 50 Words per tier, Coverage on the odd-id Tatoeba sentences, and the
sources with their licenses.

### Splitter (`lexicon_data/pack_tools.dart`)

- Tier `none` is allowed in the Tier_Assignment and as `--default-tier none`. With tiers given, a
  language still gets `core` and `ext` only if it has a `core` lexeme.
- `temp.lex` holds only the selected lexemes. The copy rules are unchanged, so excluded lexemes and
  everything they own are left out. A corpus sentence is copied only when linked to a selected
  lexeme.
- `compareSplit(..., selection: tierFile)` compares the packs with the release restricted to the
  selected lexemes.
- The catalog lists the selection sources and their licenses per pack (`sources`).

### Search (`lexicon_search`, `lexicon_sdk`)

`MultiPackSearchEngine(engines, {List<Set<LanguageCode>>? languages})`. With a source language,
`search` and `autocomplete` skip the engines whose languages do not include it. `openPacks` passes
each pack's languages.

### Size report (`import_pipeline/tool/size_report.dart`)

Per table and index: page count and bytes from the `dbstat` virtual table when SQLite has it,
otherwise an estimate from column lengths. It runs on the full release and on each pack. Its
output decides D9.

## Correctness properties

Glados with at least 100 runs, each test tagged `// Feature: vocabulary-selection, Property VS<n>`.

| # | Property | Requirements |
|---|---|---|
| VS1 | For random Words, scores and configs: core has at most `coreSize` Words, core + ext at most `maxWords`, every Curated_List Word in the release is in core (when the list fits), no form-of-only lexeme is selected, and all lexemes of a Word share its tier | 2.2, 2.3, 2.4 |
| VS2 | Ranking is total and deterministic: the same inputs in any line order give the same `tiers.tsv` | 2.1, 2.7 |
| VS3 | A split with tier `none` equals, table by table, the release restricted to selected lexemes, and Hard_References resolve | 3.1, 3.2, 3.4 |
| VS4 | For random form-of entries and targets: every form resolves through `findByForm` to its target lexemes, never equals the lemma, and is unique per lexeme | 4.1, 4.5, 4.6 |
| VS5 | `MultiPackSearchEngine` with a source language returns the same results as without skipping packs | 6.1 |

## Error handling

| Case | Result |
|---|---|
| Source or list without a license, or with an NC or ND license | Exit 65, naming the source |
| Malformed cBpack file or config | Exit 65 |
| A Curated_List larger than `coreSize` | Exit 65 (the config is contradictory) |
| A language in the config but not in the release | Warning in the report, no tiers |

## Testing and trial

- **Unit tests:**
  - cBpack reader on a generated file;
  - each signal on fixtures;
  - adapter mapping of `form_of`, `alt_of`, `forms` and tags;
  - FormLinker and linker matching through forms;
  - the splitter with `none`;
  - search skipping.
- **Trial:**
  1. Rebuild 2026.12.10 as 2026.12.12 with forms and metadata.
  2. Run the selector for `en` and `vi`, then split.
  3. Run the size report, `split_check` against the selection, the spot check, and a Vietnamese
     timing check.
  4. Record sizes, gzip sizes, counts, Coverage and durations.
- **Inputs to download (license checked at download time):**
  - wordfreq `large_en.msgpack.gz` and `small_vi.msgpack.gz` from the wordfreq repository (data
    CC BY-SA 4.0);
  - NGSL 1.2, NAWL, TSL and BSL from newgeneralservicelist.com (CC BY-SA 4.0).

## Documentation

- ADR 0010: Vocabulary selection (D1 to D10).
- `docs/data-import-pipeline.md`: forms, metadata, FormLinker, `select_vocabulary`.
- `docs/data-sources-and-licensing.md`: wordfreq, the NGSL lists, and the license of the
  Tier_Assignment.
- `docs/data-architecture.md`: selection before split.
- SDK `CHANGELOG.md`.
