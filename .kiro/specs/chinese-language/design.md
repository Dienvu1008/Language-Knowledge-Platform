# Design Document: Chinese

Status: approved by the user (D1 to D10), 2026-12-14.

## Overview

```mermaid
flowchart LR
  EW[Kaikki: Chinese entries of enwiktionary\nEnglish glosses] --> I[import]
  ZW[Kaikki: zhwiktionary Chinese entries\nChinese definitions + translations] --> I
  CE[CC-CEDICT\nTraditional, Simplified, pinyin, English] --> I
  T[Tatoeba cmn, cmn-eng, cmn-vie, cmn-deu] --> I
  O[en, vi, de sources as in 2026.12.14] --> I
  WF[wordfreq large_zh] --> I
  I --> R[release 2026.12.16\nen + vi + de + zh]
  R & S[selection config with zh] --> SEL[select_vocabulary]
  SEL --> SP[split_release]
  SP --> P[8 packs, zh packs with Word_Frequency]
  P --> SDK[SDK: Chinese segmenter, Simplified and\nTraditional lookup and search, pinyin]
```

Chinese differs from the earlier languages in three ways: it is written without spaces, so
tap-to-look-up, example linking, corpus counts and Coverage all need Segmentation; it has two
character sets; and its pronunciation is written in pinyin. The rest (packs, selection,
translations by language, indirect translations through English) is reused as it is.

## Decisions

| # | Question | Options | Proposal | Why |
|---|---|---|---|---|
| D1 | Lemma and Traditional spelling | (a) the lemma is Simplified; the Traditional spelling, when it differs, is a LexemeForm of a new kind `LexemeFormKind.traditional`; (b) the same, with the existing kind `alternativeSpelling`; (c) one Lexeme per script | **(a)** | One entry per Word. wordfreq counts in Simplified ("Oversimplified Chinese"), so selection can use the lemma directly. A dedicated kind lets the client label the Traditional spelling and lets lookup and search find it. Adding an enum value is additive; an exhaustive `switch` needs a case (CHANGELOG). |
| D2 | Joining the three sources | (a) one Word = the same Simplified lemma and the same toneless-normalized pinyin; part of speech is taken from the first source that has one (CC-CEDICT has none); an entry without pinyin joins the only Word with its lemma, else stays alone; (b) the existing key (lemma and part of speech), so CC-CEDICT entries stay separate | **(a)** | With (b) every common word would show two entries (one without part of speech). Pinyin separates true homographs: 行 xíng "to go" and 行 háng "row" stay two Words. Implemented as a merge key option for `zh` in the publisher; other languages keep their key, so their identifiers do not change. |
| D3 | Pinyin | (a) a LexemeForm of a new kind `LexemeFormKind.romanization`, with tone marks; IPA, when a source gives it, stays a Pronunciation; (b) a Pronunciation row with pinyin in the IPA column; (c) a new pronunciation column (schema change) | **(a)** | Pinyin is a spelling of the word, not IPA. As a form it needs no schema change, is returned by `getForms`, and can later be searched. CC-CEDICT tone numbers are converted to tone marks by the standard placement rule. |
| D4 | Segmentation algorithm | (a) most probable path over the dictionary words in the text: each Word scores its Zipf value minus 9 (log10 of its probability), a character outside every Word scores a fixed penalty; ties go to fewer tokens, then to the longer first token; (b) greedy longest match | **(a)** | As the user decided. It splits 研究生命 as 研究 + 生命 where greedy longest match gives 研究生 + 命. Dynamic programming over the text is linear in its length times the longest Word (8 characters), and is deterministic. |
| D5 | Where Word_Frequency comes from at read time | (a) a new pack table `word_frequency(language_code, word, zipf)`, written by `split_release` from the selection's Zipf values into the pack of the Word's tier; pack format 5; (b) frequencies derived from the tier only (core above ext) | **(a)** | (b) cannot tell 生命 from 研究生. The table is small (about 100,000 rows, a few MB). Format 4 packs open unchanged; a format 5 pack needs this SDK version or later. User_Entries get a fixed Zipf of 3. |
| D6 | Where the segmenter lives | (a) a pure `ChineseSegmenter` in `lexicon_core`, used by the Chinese tokenizer (`lexicon_interactive_text`), the example linker and the selection's corpus counts and Coverage (`import_pipeline`); (b) one copy per package | **(a)** | The same text is segmented the same way at build and at read time. `lexicon_core` already holds the language strategies; the layering stays the same. |
| D7 | Frequencies at build time | (a) the build config names the wordfreq file for `zh`; the linker segments with it and the release's lemmas, before selection runs; (b) link Chinese sentences by greedy longest match | **(a)** | Same results as read time without waiting for selection. |
| D8 | Lookup of a tapped token | (a) the Word the token is (exact lemma or Traditional form), then, for a Word of two or more characters, each of its characters that is a Word, marked `LookupMatchKind.characterPart`; (b) the Word only | **(a)** | Learners often want the meaning of one character too. The Word stays first. |
| D9 | Search by Traditional spelling | (a) search also matches Chinese queries against LexemeForms of kind `traditional` (exact and prefix, through the existing form index), mapped to their Lexeme; (b) convert the query to Simplified with a character table | **(a)** | Uses data already in the pack; a character table is not exact for words (乾 is 干 or 乾). Search ranking of other languages is unchanged. |
| D10 | Release | (a) one release 2026.12.16 with en, vi, de and zh, split into eight packs; (b) a Chinese-only release | **(a)** | As the user decided; cross-language translations and Tatoeba links are built in one pass, and the trial checks that en, vi and de keep their dictionary records. |

## Components

**Import (`import_pipeline`)**
- `CedictAdapter` (new): reads `cedict_1_0_ts_utf-8_mdbg.txt` lines `Traditional Simplified [pin1
  yin1] /gloss/gloss/`, skips comments, emits a Lexeme (Simplified lemma), a Traditional form, a
  romanization form and one sense per gloss (English). Classifier notes (`CL:`) and "variant of"
  glosses become senses as written.
- `KaikkiAdapter`: for Chinese entries, the lemma is the entry's Simplified form (from its
  `forms` tagged Simplified, else the word itself); Traditional and pinyin forms from `forms` and
  `sounds` tagged Mandarin/Pinyin.
- Publisher: merge key for `zh` (D2); `LexemeFormKind.traditional` and `romanization` stored in
  `lexeme_form.kind`.
- `ExampleLinker`: for `zh`, tokens come from `ChineseSegmenter` with the configured wordfreq file
  and the release's lemmas and Traditional forms (D7).
- Build config `docs/releases/2026.12.16.build.json`: the 2026.12.14 sources, plus
  `kaikki-enwiktionary` reading the Chinese dump, `kaikki-zhwiktionary`, `cedict`, and Tatoeba
  with `cmn` (`cmn-eng`, `cmn-vie`, `cmn-deu` links). `translationIndexLanguages` keeps the
  existing translation identifiers.

**Selection**: a `zh` entry: wordfreq `large_zh`, Tatoeba `cmn` counts through Segmentation, the
rules of the other languages, `capitalizedPenalty` 0. The selection writes each selected Word's
Zipf value for `split_release` (D5).

**Packs (`lexicon_data`)**: format 5 with the optional `word_frequency` table;
`KnowledgePackSet.wordFrequencies(language)`.

**Text handling (`lexicon_core`, `lexicon_interactive_text`)**
- `ChineseSegmenter(isWord, zipf, {maxWordLength = 8, unknownPenalty})`.
- `ChineseStrategy`: Han runs segmented, other runs as `DefaultUnicodeStrategy`.
- `DefaultLookupEngine`: Traditional forms resolve through `findByForm`; character parts (D8).
- SDK registers `ChineseStrategy` for `zh` with the pack frequencies and the user dictionary.

**Search (`lexicon_search`)**: Traditional forms (D9).

**Reference_Client**: Simplified lemma as headword, Traditional spelling and pinyin under it.

## Correctness properties

- **ZH1 Segmentation.** For random Word sets with random Zipf values and random texts made of
  Words and other characters, the tokens concatenate to the text, every token of two or more
  characters is a Word, the result is the same on every run, and no other segmentation into Words
  and single characters has a higher score (checked by brute force on short texts).
- **ZH2 Pinyin.** For random syllables with tones 1 to 5, the tone mark is placed by the standard
  rule (a or e first, ou on the o, else the last vowel; ü for v and u:), and removing the marks
  gives back the toneless syllable.
- **ZH3 CEDICT reader.** For random entries written as CEDICT lines, the reader returns the same
  Traditional, Simplified, pinyin and glosses; malformed lines are reported and skipped.
- **ZH4 Script.** For random Words with differing Traditional spellings, lookup and search by the
  Traditional spelling return the same Lexemes as by the Simplified one.
- **ZH5 Packs.** The existing pack properties (lossless split, self-contained packs) hold with
  four languages and the `word_frequency` table.

## Testing and trial

- Unit tests for the CEDICT reader, pinyin conversion, the Chinese Kaikki mapping, the merge key,
  the segmenter on known sentences (研究生命起源, 我们在北京大学学习), lookup and search by
  Traditional spelling, and the client's display.
- Trial: build 2026.12.16, select, split into eight packs, size report, split check, spot check
  (中国, 學習 and 学习, 研究生命起源, 行 xíng/háng, a Tatoeba sentence), segmentation and lookup
  latency, and the comparison of the en, vi and de packs with 2026.12.14.
