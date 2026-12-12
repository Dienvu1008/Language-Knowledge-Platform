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

## Consequences
- German lookup depends on the installed Words: a compound whose parts are not in the packs is not split.
- An indirect translation is only as good as the English sense it goes through; it is always marked and names that sense.
- Indirect translations need the English pack. Without it, only direct translations are returned.
- An app with an exhaustive `switch` over `LookupMatchKind` must add the two new cases. The CHANGELOG says so.
- Chinese and Korean need their own tokenizers; the per-language `compoundSupport` and `TranslationEntry` carry over unchanged.
