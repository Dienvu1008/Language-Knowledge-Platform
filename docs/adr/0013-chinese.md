# ADR 0013: Chinese

Status: Accepted (decisions D1 to D10 approved by the user, 2026-12-14)

## Context
Chinese is the second new language, after German and before Korean. The app is commercial, so no source with a non-commercial (NC) or no-derivatives (ND) license may be used. Chinese is written without spaces, so tap-to-look-up, example linking, corpus counts and Coverage all need word segmentation. It has two character sets (Simplified and Traditional), and its pronunciation is written in pinyin. Learners read both scripts and want the pinyin and the meaning of single characters too.

Spec: `.kiro/specs/chinese-language/`.

## Options considered
- **Sources:** English Wiktionary's Chinese entries, Chinese Wiktionary (zhwiktionary) and CC-CEDICT (CC BY-SA 4.0), all three; a curated HSK list (no list with a usable license was found, so frequency only).
- **Lemma and script:** a Simplified lemma with the Traditional spelling as a form of a new kind; the same with the existing kind `alternativeSpelling`; one Lexeme per script.
- **Joining sources:** Simplified lemma plus toneless pinyin; the existing key (lemma and part of speech).
- **Pinyin:** a form of a new kind; a Pronunciation row; a schema change.
- **Segmentation:** most probable path over the dictionary Words; greedy longest match.
- **Frequencies at read time:** a pack table written from the selection; frequencies derived from the tier.
- **Search by Traditional spelling:** the Traditional forms in the pack; a character conversion table.
- **Release:** a Chinese-only release; one release with en, vi, de and zh.

## Decision
- **D1** The lemma is the Simplified spelling. A differing Traditional spelling is a LexemeForm of the new kind `LexemeFormKind.traditional`.
- **D2** One Word = the same Simplified lemma and the same toneless pinyin. The part of speech comes from the first source that has one (CC-CEDICT has none). An entry without pinyin joins the only Word with its lemma, else stays alone. 行 xíng "to walk" and 行 háng "row" stay two Words. Other languages keep their merge key.
- **D3** Pinyin is a LexemeForm of the new kind `LexemeFormKind.romanization`, with tone marks (CC-CEDICT's tone numbers are converted by the standard placement rule). IPA, when a source gives it, stays a Pronunciation.
- **D4** Segmentation takes the most probable path: a Word scores its Zipf value minus 9, a character that is no Word scores −12; ties go to fewer tokens, then to the longer first token. 研究生命 is 研究 + 生命, where greedy longest match gives 研究生 + 命.
- **D5** Pack format 5 adds `word_frequency(language_code, word, zipf)`, written by `split_release` from the selection's Zipf values into the pack of each Word. Format 4 packs open unchanged. User_Entries get the default Zipf value 3.
- **D6** One `ChineseSegmenter` in `lexicon_core`, used by the tokenizer, the example linker and the selection, so build and read time segment alike.
- **D7** The build config names the wordfreq file for `zh` (`"segmentation": {"zh": ...}`); the example linker segments with it and the release's lemmas and Traditional forms.
- **D8** Lookup returns the Word (by lemma or Traditional spelling), then each of its characters that is a Word, as `LookupMatchKind.characterPart`.
- **D9** Search also matches Chinese queries against Traditional forms (exact and prefix).
- **D10** One release, 2026.12.16, with en, vi, de and zh, split into eight packs.

Implementation choices made within the approved design:
- CC-CEDICT entries get the part of speech `unknown`; the Reference_Client shows no part of speech for it. A capitalized CC-CEDICT pinyin is not taken as a proper noun, since surname lines share the Word with common words.
- From Kaikki, only Mandarin is kept: translations into Chinese only when Mandarin and Simplified (Traditional duplicates, Dungan, Hokkien and other varieties are skipped), and only Mandarin IPA. `soft-redirect` entries (the Simplified pages pointing to the Traditional main entry) are skipped; the main entry carries the Simplified form.
- `excludeHanLemmas` does not apply to the Chinese entries themselves (`hanLanguages`).
- `ChineseStrategy` segments runs of Han characters and treats other runs like `DefaultUnicodeStrategy`, so Latin words and digits in Chinese text stay whole.
- The selection writes `word_frequencies.tsv` with the Zipf value the segmenter used for each Word and Traditional spelling (`LanguageSelection.wordFrequencies`); `split_release --frequencies` writes the rows of each Chinese pack's lemmas and Traditional spellings, with NULL for a Word without a value. Packs of other languages have no `word_frequency` table.
- For Chinese, lookup also reads Traditional forms after an exact lemma match: 乾 is the Traditional spelling of 干 "dry" and the lemma of 乾 qián. Character parts do not make a result ambiguous.
- The SDK reads the Chinese Words once at open (`KnowledgePackSet.wordFrequencies`, or the lemmas of an older pack) and the Chinese User_Entries again after each Chinese write.
- The Reference_Client shows the Simplified headword, the pinyin under it and "Traditional: …", and labels a character part in the Lookup sheet.

Changes after the first trial (2026-12-16):
- **Mandarin translations from the English Wiktionary.** Its translation tables write Mandarin mostly with the code `cmn` (63,782 against 2,610 `zh` in the first 200,000 entries) and as "詞典 /词典" when the scripts differ. Only `zh` items were read and their text kept whole, so en-core got 2,453 translations into Chinese and 中国 no indirect translation. `cmn` now counts as Mandarin, and the Simplified part after " /" is the target text (`KaikkiAdapter.mandarinSimplified`).
- **Redirect stubs.** 505 senses in zh-core were zhwiktionary notes such as "__NOTITLECONVERT__ 關於「习」的發音和釋義，請見「習」。"; senses with a MediaWiki magic word or that note are skipped (`KaikkiAdapter.isRedirectGloss`).
- **Sense order.** The senses of a Chinese Word follow each source's dump order, so 中国 starts with "China" and not with the Chūgoku region of a later entry. Other languages keep their order.
- **Indirect translations and part of speech.** A lexeme with part of speech `unknown` (2,570 in zh-core, from CC-CEDICT only) goes through English senses of any part of speech. For Chinese, "noun" and "name" count as one (approved by the user, 2026-12-16), since a Chinese Word joins the noun and proper-noun entries of its sources: 中国 (noun) gets "Trung Quốc" through English "China" (name). German and the other languages keep the strict rule.
- **Build time.** The build took 16 h 2 min; 8.6 h of it was the Chinese merge step, which looked up each lexeme's sense count in a table without a key. The table now has one.

## Consequences
- Segmentation is only as good as the installed Words and their frequencies: without the ext pack, rarer Words split into shorter ones or single characters.
- A text in Traditional script is segmented and looked up through the Traditional forms; a Traditional spelling missing from every source is not found.
- Translations into Vietnamese come mostly indirectly through English (D7 of ADR 0012), since the sources have few direct ones.
- An app with an exhaustive `switch` over `LexemeFormKind` or `LookupMatchKind` must add the new cases. The CHANGELOG says so.
- Korean can reuse the per-language strategy registration and the `word_frequency` table if it needs frequencies at read time.
