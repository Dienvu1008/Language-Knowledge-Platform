# Interactive Lookup

Package: `lexicon_interactive_text` (depends on `lexicon_core`, `lexicon_search`). No Flutter dependency.

```dart
abstract class LookupEngine {
  List<Token> tokenize(String text, LanguageCode sourceLanguage);
  Future<LookupResult> lookupToken(
    Token token,
    String surroundingText,
    LanguageCode sourceLanguage,
    LookupContext context,
  );
}
```

## Tokenization
`tokenize` delegates to the `LanguageStrategy` registered for the source language (default: Unicode strategy). It never splits on plain whitespace.
- English: Unicode word segmentation plus a greedy longest-match for multiword expressions, collocations and phrasal verbs at each token boundary.
- Vietnamese: space-delimited at the syllable level, so a syllable-aware segmenter uses longest-match against known multi-syllable headwords.
- Each `Token` has offsets resolving to a contiguous, non-empty substring of the original text.

## Resolution order in `lookupToken`
1. Multiword match containing the token in the surrounding text.
   1b. English only, when step 1 found nothing: a phrasal verb whose verb is inflected ([ADR 0018](adr/0018-inflected-phrasal-verbs.md)). "I looked up the word": a tap on "looked" or on "up" gives "look up" first, with kind `multiword`; "gave up" gives "give up"; "picked it up" gives "pick up" (one object pronoun between verb and particle). The verb's lemmas come from `LexemeForm`, and the phrase must be a multiword headword of the packs; only its verb entries are returned. The tokenizer is unchanged: "looked" and "up" stay two tokens.
   `LookupResult.phrase` is the span of the surrounding text the multiword candidates belong to ("looked up", "picked it up") when it is longer than the token, for highlighting.
2. Exact lemma match.
3. Inflected-form match, resolved to its lemma through `LexemeForm`. Forms are read even after an exact lemma match, since a form can also be a lemma of its own: "looked" is an adjective and the past tense of "look", and both are returned. Not for Vietnamese (`uninflectedLanguages`), whose packs store combining words as `inflection` forms: there forms are read only when nothing else matched.
4. German only: the separable verb the token belongs to.
5. German only, when nothing matched: the parts of a compound.
6. Chinese only: each character of a Word of two or more characters that is itself a Word.
7. Not-found result containing the token and context.

Relevance counts the content words a sense's definition shares with the surrounding text; the function words of the text's language and of the definition's language (`defaultStopWords`: en, vi, de) are left out. Multiple candidates are returned ordered by relevance to the `LookupContext` and marked `isAmbiguous`. Multiword candidates come first, then separable verbs; compound parts keep the order of the word. The supplied `LookupContext` is returned unchanged on the result.

## German ([ADR 0012](adr/0012-german.md))
`DefaultLookupEngine(compoundSupport: {'de': CompoundLookupSupport(isWord: ...)})` turns on steps 4 and 5. `isWord` answers for the single-word lemmas of the installed packs and the user dictionary; the SDK supplies it.
- **Compounds** (`CompoundSplitter`): parts of at least 3 letters that are Words, with the linking elements s, es, n, en, e, er, ens between them. A non-initial part is tried capitalized ("Haustür" → Haus + Tür, "Arbeitszimmer" → Arbeit + s + Zimmer). The fewest parts win, then the longest last part, then frequency, then code point order. A Word is never split. `LookupResult.compound` holds the split.
- **Separable verbs** (`resolveSeparableVerb`): a clause ends at punctuation or before a conjunction (`germanClauseOpeners`). A tapped particle at the end of its clause is joined with the verb forms before it; a tapped verb form is joined with the particle that ends its clause. Joins that are Words are returned ("rufe … an" → "anrufen"). A particle that does not end its clause ("Ich denke an dich") is a preposition and is left alone.

## Chinese ([ADR 0013](adr/0013-chinese.md))
- **Segmentation** (`ChineseStrategy`, `ChineseSegmenter` in `lexicon_core`): runs of Han characters are split by the most probable path over the installed Words; a Word scores its Zipf value minus 9 (from the packs' `word_frequency`, 3 for a User_Entry or a Word without a value), a character that is no Word −12. Ties go to fewer tokens, then to the longer first token. "研究生命起源" → 研究 | 生命 | 起源. Latin words and digits in Chinese text stay whole.
- **Traditional spelling.** A token in Traditional script resolves through its `traditional` LexemeForm (step 3). Since forms are read even after an exact lemma match, a Traditional spelling that is another Word's lemma (乾) returns both.
- **Character parts** (step 6): `LookupMatchKind.characterPart`, after the Word, in the order of the characters, by lemma or Traditional form. They do not make the result ambiguous.

## Lookup_Session
`LookupSession` is an immutable stack of `LookupEntry` with `push`, `back` and `isActive`.
- Back with more than one entry removes the top and restores the previous context.
- Back with exactly one entry ends the session.
- N pushes followed by N backs return to the initial state.
- The Reference_Client binds one session to one bottom sheet and never opens a second sheet while `isActive`.

## Lookup_History
Stored only in the User_Database. Each completed lookup adds an entry (Stable_Identifier, query text, context, timestamp) unless history is disabled. Retrieval is newest first. Users can delete one entry or clear all.

## Performance
At 100,000 Lexemes, lookup p95 latency target is 50 ms. See [performance-strategy.md](performance-strategy.md).
