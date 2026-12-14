# ADR 0012: German

Status: Accepted (decisions D1 to D10 approved by the user, 2026-12-12)

## Context
The platform had English and Vietnamese. German is the first of the new languages (then Chinese and Korean). The app is commercial, so no source with a non-commercial (NC) or no-derivatives (ND) license may be used. Learners want to read German text with tap-to-look-up, including long compounds and split verbs, and want the Vietnamese and English translations of a German word side by side, even where the dictionary has no Vietnamese translation.

Spec: `.kiro/specs/german-language/`.

## Options considered
- **Dictionary sources:** German Wiktionary (dewiktionary) only; English Wiktionary's German entries only; both.
- **Translation languages:** every language Wiktionary has (about 150 for "Haus"); only the languages of the build config.
- **Curated word list:** Goethe-Institut lists (copyrighted); IDS DeReWo (CC BY-NC, excluded); Deutsch im Blick (CC BY); frequency only.
- **Compounds:** split at build time into relations; split at lookup time against the installed Words; a statistical splitter.
- **Separable verbs:** resolve in lookup; leave for later.
- **Indirect translations:** store them in packs at build time; compute them at read time.
- **Release:** a German-only release; one release with en, vi and de.

## Decision
- **D1** Both Wiktionaries. Lexemes with the same lemma, language and part of speech from the two sources are merged (`mergeLexemes`).
- **D2** Only the translation languages of the build config are imported (vi, en, de).
- **D3** The curated list is the Deutsch im Blick vocabulary (COERLL, CC BY 4.0), read from the ghrgriner/deutsch-im-blick deck (CC BY-SA 4.0), column `de1`. Frequencies come from wordfreq `large_de`.
- **D4** Compounds are split against the Words of the installed packs and the user dictionary, with the linking elements s, es, n, en, e, er, ens and parts of at least 3 letters. The split with the fewest parts wins, then the longest last part (the head), then the highest frequency, then code point order. A non-initial part is looked up capitalized ("tür" → "Tür"). A word that is itself a Word is never split.
- **D5** Splitting happens at lookup time, and only when the tapped word has no entry.
- **D6** Separable verbs are resolved in lookup: a particle at the end of its clause, or a verb form whose clause ends in a particle, gives particle + lemma ("rufe … an" → "anrufen") before the stem's own entry. Punctuation and coordinating or subordinating conjunctions bound the clause.
- **D7** Indirect translations are computed at read time: the English senses whose German translation equals the lemma, then their translations into the requested language. Nothing is stored in packs.
- **D8** Indirect translations belong to the Lexeme (at most 5 English senses), or to its sense when the Lexeme has only one.
- **D9** `SdkKnowledge.getTranslationsByLanguage(lexemeId, {senseId, languages, includeIndirect})` returns `TranslationEntry` values with `translation`, `isIndirect`, `viaSense` and `viaTranslation`.
- **D10** One release, 2026.12.14, with en, vi and de, split into six packs.

Implementation choices made within the approved design:
- The Kaikki adapter gained two options, both off by default so English and Vietnamese records do not change: `splitTranslationLists` (dewiktionary writes "call , to call up" in one field) and `linkBySenseIndex` (dewiktionary links entry-level translations to senses by `sense_index`).
- The design planned a part-of-speech mapping table for D1. Kaikki's dewiktionary extraction already writes the same codes as the English one ("noun", "verb"; the German name is in `pos_title`), so no table was needed.
- `readCuratedList` gained `listSeparator`, `stripPrefixes` and `cleanup` for deck cells with several headwords ("der Student, die Studentin").
- German selection uses `capitalizedPenalty: 0.0`, since every German noun is capitalized.
- `CompoundSplitter`, `resolveSeparableVerb` and `GermanStrategy` live in `lexicon_interactive_text`. `DefaultLookupEngine` takes `compoundSupport` per language; candidates have the new kinds `LookupMatchKind.separableVerb` and `LookupMatchKind.compoundPart`, and `LookupResult.compound` holds the split.
- The SDK reads the German single-word lemmas once at open (`KnowledgePackSet.singleWordLemmas`) and the German User_Entries again after each German write.
- Words that are also articles or prepositions ("die", "seit", "während") are not clause openers: German sets subordinate clauses off with commas, which already end a clause.
- `PivotTranslations` (`lexicon_data`) finds the English senses through `translation_fts` (`KnowledgePackSet.translationsWithTarget`) and then checks the exact text, so no index or schema change was needed.
- The Reference_Client shows translations grouped by language in Display_Languages order (default `[vi, en]`), marks indirect ones "via English: <sense>", and shows a compound as "Haustür = Haus + Tür" in the Lookup sheet.

Changes after the first trial (approved by the user, 2026-12-13):
- **Stable translation ids.** Adding German to the English Wiktionary's target languages shifted the numbering of its other translations, so 21,651 Vietnamese translations in the English packs got new ids. The Kaikki option `translationIndexLanguages` (vi, en) numbers those translations as before and gives each other language its own counter (`#tde0`).
- **Sentence translations are kept.** With German pairs, more English sentences compete for the 5 places of each English Word; an English sentence that lost its place was deleted together with the translation of a linked Vietnamese sentence (vi-core lost 6,712 of about 10,700). A corpus sentence that translates a linked sentence now gets one link, after the capped ones, to its least linked candidate Word. A lexeme can so show more than 5 sentences.
- **Ranking prefers translated sentences.** Among sentences of the preferred length, those with translations into more languages come first.
- **Function words per language.** German function words are ignored when choosing the sense that fits the context ("ist" made the astrology sense of "Haus" first). Stop words now apply per language, the text's and the definition's, since "die" is a German function word and an English verb.
- **Indirect translations keep the part of speech.** Only English senses of the same part of speech are used (the place name "Haus" got "nghị viện" through a noun sense of "house").
- **Closest English sense first** (after the second trial, approved 2026-12-14). The English senses an indirect translation goes through are ordered by the content words they share with the German lexeme's English definitions, then by translation id. "anrufen" ("to call, to ring (by telephone)") so gets "gọi điện thoại" through "To telephone (someone)" before "kêu" through "To reach out with one's voice".
- **Build time.** The first build took 5 h 37 min, 4 h 13 min of it after reading the sources. `tool/publish_probe.dart` on the finished release showed that the example linker's lemma lookups dominate: about 68 queries per corpus sentence, almost all for n-grams that match nothing, at 10 ms per sentence with a warm cache (about 990,000 corpus sentences in the build). `LemmaKeyFilter`, a sorted array of 64-bit hashes of every lemma, lowercased lemma and form (7.3 million keys, built in 18 s), now answers those misses without a query: 90% fewer queries and 7 times faster on the same sample. The links are the same, since only texts that were never added are skipped. The query for unreferenced source records took 34 min on the finished release (12.3 million rows); it is needed and stays as it is. The import CLI prints the duration of each publish step (`[publish] ...`) for the next build.

## Consequences
- German lookup depends on the installed Words: a compound whose parts are not in the packs is not split.
- An indirect translation is only as good as the English sense it goes through; it is always marked and names that sense.
- Indirect translations need the English pack. Without it, only direct translations are returned.
- An app with an exhaustive `switch` over `LookupMatchKind` must add the two new cases. The CHANGELOG says so.
- Chinese and Korean need their own tokenizers; the per-language `compoundSupport` and `TranslationEntry` carry over unchanged.
