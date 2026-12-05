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
2. Exact lemma match.
3. Inflected-form match, resolved to its lemma through `LexemeForm`.
4. Not-found result containing the token and context.

Multiple candidates are returned ordered by relevance to the `LookupContext` and marked `isAmbiguous`. The supplied `LookupContext` is returned unchanged on the result.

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
