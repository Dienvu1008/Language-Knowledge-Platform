# Requirements Document: Chinese

## Introduction

Step 4 of the plan the user approved on 2026-12-10 adds new languages: German (done, ADR 0012),
then Chinese, then Korean. The user decided on 2026-12-14 to add them one at a time; this feature
adds Mandarin Chinese as the fourth language.

The user's answers of 2026-12-14:
- dictionary sources: the Chinese entries of the English Wiktionary, the Chinese Wiktionary, and
  CC-CEDICT;
- word selection by frequency only (wordfreq `large_zh` and Tatoeba counts): no HSK list, since
  the official HSK lists are a government standard whose free use is not certain;
- word segmentation for tap-to-look-up by the most probable path over dictionary words, weighted
  by word frequency;
- Simplified and Traditional characters both shown and both searchable, with pinyin;
- Vietnamese translations mostly indirect through English, as for German;
- one release with en, vi, de and zh, with `zh-core` and `zh-ext` packs.

"Platform Requirement N" refers to `.kiro/specs/language-knowledge-platform/requirements.md`,
"Selection Requirement N" to `.kiro/specs/vocabulary-selection/requirements.md`, "German
Requirement N" to `.kiro/specs/german-language/requirements.md`.

Out of scope:
- Korean (the next feature).
- Cantonese and other Chinese languages, Zhuyin (Bopomofo), handwriting input.
- Chinese speech recognition and pronunciation assessment beyond the speech engine's per-language
  support.
- Publishing the release or the packs.

## Glossary

- **Simplified** / **Traditional**: The two standard character sets of written Chinese.
- **Pinyin**: The romanization of Mandarin, shown with tone marks ("pīnyīn"); the CC-CEDICT
  source writes tone numbers ("pin1 yin1").
- **Segmentation**: Splitting a Chinese text, written without spaces, into Words.
- **Word_Frequency**: The Zipf value of a Chinese Word from wordfreq, kept in the Chinese packs
  for segmentation.
- **Gloss_Source**: The English Wiktionary's Chinese entries (English glosses).
- **Definition_Source**: The Chinese Wiktionary's Chinese entries (Chinese definitions and
  translation tables).
- **CEDICT_Source**: CC-CEDICT, a Chinese-English dictionary with Traditional and Simplified
  headwords, pinyin and English glosses.

## Requirements

### Requirement 1: Chinese sources

**User Story:** As a learner of Chinese, I want Chinese entries with meanings I can read.

#### Acceptance Criteria

1. THE import SHALL read the Gloss_Source, the Definition_Source and the CEDICT_Source, each with
   its license (CC BY-SA 4.0) and attribution, under the existing license gate (Platform
   Requirement 4.13). A new adapter SHALL read the CEDICT format.
2. One Word SHALL be one Lexeme where the sources agree on it (design D2); every sense keeps its
   own source record.
3. Each Chinese Lexeme SHALL have its Simplified lemma, and its Traditional spelling as a form
   when it differs.
4. Pinyin SHALL be stored for each Lexeme where a source gives it, with tone marks.
5. Translation tables of the Definition_Source SHALL be imported for the configured target
   languages (vi, en, de), sense-level where the source names the sense.
6. Tatoeba Mandarin (`cmn`) sentences SHALL be imported with links to Chinese Lexemes and with
   their English, Vietnamese and German translations (PM-1 rules), linked through Segmentation.
7. Records of the en, vi and de sources SHALL keep their Stable_Identifiers.

### Requirement 2: Vocabulary selection

**User Story:** As a learner, I want the Chinese core to hold the words I meet first.

#### Acceptance Criteria

1. Chinese SHALL be selected with wordfreq Zipf values and Tatoeba counts (counted through
   Segmentation), within 20,000 core and 100,000 Words in total. No curated list is used.
2. A Word written in Traditional characters SHALL count as its Simplified Word.
3. The selection report SHALL show the core tail and Coverage as for the other languages.

### Requirement 3: Chinese text handling

**User Story:** As a learner reading Chinese, I want to tap a character and get the word it
belongs to.

#### Acceptance Criteria

1. A Chinese tokenizer SHALL be registered for Chinese packs. It SHALL segment a text into the
   most probable sequence of Words of the installed packs and the user dictionary, by
   Word_Frequency, and SHALL be deterministic.
2. Characters that belong to no Word SHALL become single-character tokens; Latin words, digits and
   punctuation SHALL be tokenized as today.
3. Traditional and Simplified text SHALL segment and resolve to the same Lexemes.
4. Lookup of a tapped token SHALL return the Word it belongs to; when the token is a Word of two
   or more characters, its characters SHALL be available as candidates after it.
5. Search SHALL find a Chinese Word by its Simplified or Traditional spelling.

### Requirement 4: Display

**User Story:** As a learner, I want to see how a Chinese word is written and pronounced.

#### Acceptance Criteria

1. THE SDK SHALL return a Chinese Lexeme's Simplified lemma, its Traditional form and its pinyin
   with the existing entity types.
2. THE Reference_Client SHALL show the Simplified and Traditional spellings and the pinyin of a
   Chinese entry.
3. Translations by language and Indirect_Translations SHALL work for Chinese as for German
   (German Requirement 4).

### Requirement 5: Packs and size

#### Acceptance Criteria

1. Chinese SHALL be split into `zh-core` and `zh-ext` packs, lossless against the selected
   release.
2. Word_Frequency SHALL be stored in the Chinese packs so that Segmentation works offline.
3. THE trial SHALL report sizes, gzip sizes, lookup and segmentation latency and Coverage for
   Chinese, and SHALL confirm that the dictionary records of the en, vi and de packs lose no row
   and gain only rows that involve Chinese (German Requirement 5.2).

### Requirement 6: Quality and documentation

#### Acceptance Criteria

1. Property tests SHALL cover Segmentation (determinism, a segmentation that rebuilds the text,
   most probable path), pinyin conversion and the CEDICT reader, with at least 100 runs.
2. Chinese lookup SHALL meet the latency budget of Platform Requirement 6.12.
3. THE SDK API SHALL change only by additions. An ADR and the pipeline, sources, architecture,
   lookup and SDK docs SHALL describe the feature.
