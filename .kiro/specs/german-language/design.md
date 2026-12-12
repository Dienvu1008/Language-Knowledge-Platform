# Design Document: German

Status: approved by the user (D1 to D10), 2026-12-12.

## Overview

```mermaid
flowchart LR
  EW[Kaikki: German entries of enwiktionary\nEnglish glosses] --> I[import]
  DW[Kaikki: dewiktionary German entries\nGerman definitions + translations] --> I
  T[Tatoeba deu, eng-deu, deu-vie] --> I
  EN[en and vi sources as before] --> I
  I --> R[release 2026.12.14\nen + vi + de]
  R & S[selection config with de] --> SEL[select_vocabulary]
  SEL --> SP[split_release]
  SP --> P[en-core, en-ext, vi-core, vi-ext, de-core, de-ext]
  P --> SDK[SDK: German tokenizer, compound and\nseparable-verb lookup, translations by language,\nindirect translations through English]
```

German goes through the existing pipeline: two more Kaikki sources, Tatoeba German, a German
selection config, and two more packs. The new code is at read time: a German tokenizer with
compound and separable-verb handling in lookup, and translations grouped by language with
Indirect_Translations through English.

## Decisions

| # | Question | Options | Proposal | Why |
|---|---|---|---|---|
| D1 | Joining the two German sources | (a) merge Lexemes with the same lemma, language and part of speech (`mergeLexemes`), after mapping the German Wiktionary's part-of-speech names to the same codes; (b) keep two Lexemes per word | **(a)** | One entry per word, with English glosses and German definitions as its senses, each with its own source. Mapping table in the adapter options. |
| D2 | Which translation tables of the German Wiktionary to import | (a) only the languages listed in the build config (vi, en now; zh, ko later); (b) every language | **(a)** | The tables hold up to 100 languages per word; storing unused ones costs space in the German packs. Adding a language later is a rebuild. |
| D3 | Curated German list | (a) the vocabulary of "Deutsch im Blick" (University of Texas, COERLL; reported as CC BY 4.0), after checking the license on the publisher's site; (b) frequency only | **(a) if the check confirms CC BY, else (b)** | Goethe-Institut word lists are copyrighted, and the IDS DeReWo/DeReKo frequency lists are CC BY-NC, so neither can be used. Deutsch im Blick is a first-year course list (about 1,500 to 2,000 words), a reasonable core seed. |
| D4 | Compound splitting method | (a) dictionary based: split into Words present in the installed packs or the user dictionary, with linking elements -s-, -es-, -n-, -en-, -e-, -er-, -ens-; parts of at least 3 letters; fewest parts first, then the longest last part (the head); a non-initial noun part is looked up capitalized ("tür" → "Tür"); (b) a statistical splitter using frequencies | **(a)** | Needs no new data, gives only parts the learner can open, and is deterministic. Frequency (from the pack) only breaks ties between splits with the same number of parts. |
| D5 | Where splitting runs | (a) in lookup at read time, only when the tapped word has no entry; (b) at build time, stored as relations | **(a)** | Words without entries are exactly the case to handle, and the installed packs decide which parts exist. Nothing is stored. |
| D6 | Separable verbs | (a) in lookup: when the tapped token is a known separable particle (an, auf, aus, ein, mit, zu, ab, vor, nach, zurück, weg, los, fest, …) at the end of its clause, or a verb form whose clause ends in such a particle, try particle + lemma of the verb forms in that clause and return the separable verb first; (b) leave for later | **(a)** | Separable verbs are among the most common German verbs and are unreadable word by word. The clause is bounded by punctuation and subordinating conjunctions. |
| D7 | How Indirect_Translations are found | (a) at read time: English senses whose translation into German equals the German lemma, then those senses' translations into the Display_Language; (b) computed at build time and stored | **(a)** | Uses the existing index on translation targets, needs no stored rows, and appears only when the English pack is installed (Requirement 4.4). |
| D8 | Where Indirect_Translations attach | (a) to the German Lexeme (the German sense they match is unknown), at most 5 English senses in English sense order, or to the sense when the Lexeme has one sense; (b) to every German sense | **(a)** | The pivot does not say which German sense it translates; attaching to the Lexeme avoids wrong sense pairs. |
| D9 | SDK surface | (a) `SdkKnowledge.getTranslationsByLanguage(lexemeId, {senseId, languages, includeIndirect})` returning entries with `translation`, `isIndirect` and `viaSense`; existing methods unchanged; (b) change `getTranslationsOfSense` | **(a)** | Additive. Apps pick their Display_Languages, for example `[vi, en]`. |
| D10 | Release | (a) one release 2026.12.14 with en, vi and de, split into six packs; (b) a German-only release split into two packs | **(a)** | Stable_Identifiers do not change for en and vi, cross-language translations and Tatoeba links are built in one pass, and the trial can check that en and vi packs keep their content. |

## Components

**Import (`import_pipeline`)**
- `KaikkiAdapter` options for the German Wiktionary: part-of-speech map, translation target
  languages (D2), and its form-of tags (`Flexion`, …). The English Wiktionary's German entries use
  the existing options with `entryLanguages: {de}`.
- Build config `docs/releases/2026.12.14.build.json`: the en and vi sources as in 2026.12.12, plus
  `kaikki-enwiktionary-de`, `kaikki-dewiktionary`, and Tatoeba with `deu`, `eng-deu`, `deu-vie`.

**Selection**: a `de` entry in the selection config: wordfreq `large_de`, Tatoeba `deu` counts,
the curated list of D3 if confirmed, the same rules as English (phrase demotion, proper nouns out
of core, vulgar/offensive demotion).

**German text handling (`lexicon_interactive_text`)**
- `GermanStrategy`: Unicode words with multiword headwords, like `EnglishStrategy`.
- `CompoundSplitter`: pure function `split(word, isWord, {frequency})` → the best split or none
  (D4).
- `SeparableVerbResolver`: pure function over the clause tokens and a lemma test (D6).
- `DefaultLookupEngine`: for German only, after the existing match steps, separable verb first,
  then compound parts (candidates with a new `LookupMatchKind.compoundPart` and
  `LookupMatchKind.separableVerb`).

**Translations (`lexicon_data`, `lexicon_sdk`)**
- `TranslationRepository` gains nothing; a new `PivotTranslations` service reads English
  translations by target text through the Pack_Set (`translation` table, index on target
  language and folded text) and the target senses' translations (D7, D8).
- `SdkKnowledge.getTranslationsByLanguage` (D9).

**Reference_Client**: translations grouped by language in the order of a Display_Languages
setting (default `[vi, en]`), indirect ones marked "via English: <sense>"; compound parts and
separable verbs shown as lookup candidates.

## Correctness properties

- **DE1 Compound split.** For random Word sets and random concatenations of 2 to 4 Words with
  random linking elements, the splitter returns a split made only of Words, whose parts and
  linking elements concatenate to the input, never splits a Word that is itself in the set, and
  returns the same split for the same input.
- **DE2 Separable verbs.** For random clauses built from a verb form, filler tokens and a particle
  at the clause end, the resolver returns particle + lemma when that is a Word, and nothing when
  the particle is in another clause.
- **DE3 Indirect translations.** For random English and German packs, every Indirect_Translation
  returned goes through an English sense whose German translation equals the German lemma, and
  none is returned when a Direct_Translation into that language exists or the English pack is not
  installed.
- **DE4 Packs.** The existing VS3 and LP properties hold with three languages (lossless split,
  self-contained packs).

## Testing and trial

- Unit tests for the adapter options, the German strategy, compound and separable-verb lookup,
  and translations by language.
- Trial: build 2026.12.14, select, split into six packs, size report, split check, spot check with
  German words ("Haus", "Haustür", "Arbeitszimmer", "anrufen" in "Ich rufe dich an",
  "Straßenbahnhaltestelle"), Vietnamese and English translations, and a comparison of the en and vi
  packs with 2026.12.12.
