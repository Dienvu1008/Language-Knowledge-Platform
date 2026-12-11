# ADR 0010: Vocabulary selection and pack size

Status: Accepted (decisions D1 to D10 approved by the user, 2026-12-11; selection tuning approved 2026-12-11)

## Context
ADR 0009 splits a release into `core` and `ext` packs, but release 2026.12.10 had no Tier_Assignment, so every language got one `full` pack (en-full 3.56 GB). The product plan asks for about 100,000 words per language, 20,000 of them in core, and the app is commercial, so no input may carry an NC or ND license.

Spec: `.kiro/specs/vocabulary-selection/`.

## Options considered
- **Form-of entries ("ran"):** keep them as lexemes and add them as forms of the lemma; delete them at publish.
- **Selection metadata (sense tags, proper-noun and form-of flags):** a side file next to the release; new release columns.
- **Frequency inputs:** wordfreq (CC BY-SA 4.0), SUBTLEX and COCA lists (not free for commercial use), Wikipedia counts (deferred).
- **Curated lists:** NGSL only; NGSL, NAWL, TSL and BSL (all CC BY-SA 4.0).
- **Words beyond `maxWords`:** a third `rare` tier; tier `none`, in no pack.
- **Attribution text:** keep it per record; store a text shared by a whole source once.

## Decision
- **D1** Form-of entries stay lexemes in the full release, are added as `lexeme_form` of their target lemma, and are never selected.
- **D2** Sense tags and flags go into `release_metadata.sqlite`, written next to the release and not shipped.
- **D3** English Score is the wordfreq `large_en` Zipf value. NGSL, NAWL, TSL and BSL words are placed in core first.
- **D4** Vietnamese Score is the highest of: Tatoeba counts (longest match), the lowest syllable Zipf minus 0.5 per extra syllable, plus a bonus of 1 for a word that translates an English core word.
- **D5** A multiword Score is min(corpus Zipf, lowest component Zipf − 1). Without corpus evidence it is that component bound − 1.
- **D6** Words beyond `maxWords` get tier `none` and are in no pack.
- **D7** All four NGSL-project lists are curated lists.
- **D8** Tatoeba sentences with even ids count frequencies, odd ids measure Coverage.
- **D9** Measured after selection: source records took 37% of en-core, above the 25% threshold, so packs use format 4 (below).
- **D10** `MultiPackSearchEngine` skips packs that do not hold the query's source language.

Tuning after the first trial (approved by the user):
- A phrase needs `phraseMinCount` (10 for English) Tatoeba hits before the corpus counts.
- A Word whose lexemes are all `phrase` or `proverb` (phrasebook entries such as "what is her name") loses 1 (`demotePartsOfSpeech`).
- A Word with a proper-noun lexeme enters core only from a curated list or with a Score of at least 4.5 (`properNounCoreMinScore`). "London" (5.27) and "January" (5.09) stay in core, "Brunswick" (3.61) moves to ext. NGSL has no month, day or place names, so excluding all proper nouns would have removed them.
- Equal Scores are frequent (wordfreq rounds to 0.01; many Vietnamese syllables share 4.95 in `small_vi`) and were cut in code point order. Ties are now broken by corpus Zipf, then fewer parts, then mean part Zipf, then code point.
- English demotes senses tagged `vulgar` or `offensive` along with the default tags.

**Pack format 4.** Wiktionary rows of a pack share one 148-byte attribution text (352,834 rows in en-core), while each Tatoeba sentence names its author. The splitter stores a text shared by every record of a (source, dataset version, license, language) in `source_attribution` and leaves those records' `attribution_text` empty. `getSourceRecord` fills it back, so `SourceRecord` and the SDK API are unchanged, and `compareSplit` compares the resolved text. Releases stay format 3; packs are format 4 (`KnowledgeDatabase.packFormatVersion`).

Implementation choices made within the approved design:
- `WordInfo.senseTags` is a list of per-sense tag lists; a Word is demoted only when every sense carries a demote tag.
- Form-of senses tagged obsolete, archaic, dialectal, nonstandard, rare, abbreviation, acronym, initialism or clipping add no form (`KaikkiAdapter.skipFormOfTags`).
- The corpus signal needs `minCount` occurrences (default 3).
- In `ExampleLinker`, a token matching a form-of-only lexeme links to its lemma through the forms instead.
- A curated list that is not valid UTF-8 is read as Latin-1 (TSL 1.2 is Windows-1252), and a byte order mark is dropped.
- The publish stage deletes source records that no row references.
- `tool/word_signals.dart` prints what the selector sees for given Words (lexemes, metadata, Zipf of each part, Tatoeba hits); `tool/size_report.dart` measures tables and indexes.

## Consequences
- The selection is a pure function of the release, the metadata and the inputs: two runs give byte-identical `tiers.tsv` (property VS2).
- Lookups of selected words return the same exact matches over packs as over the full release, faster (spot check in `docs/implementation-status.md`). Prefix matches differ by design, since unselected words are in no pack.
- Vietnamese has 52,557 Words in the release, so core takes 38% of them and its tail is decided mostly by the syllable signal. A better Vietnamese frequency source (for example Wikipedia counts, D4) would improve it.
- Format 4 saves space on the device but not in the download, since gzip already compressed the repeated text.
- A reader of `source_record` other than `getSourceRecord` must resolve an empty `attribution_text` with `resolvedAttributionSql`.
