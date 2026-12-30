# ADR 0018: Phrasal verbs with an inflected verb in lookup

Status: Proposed (Quick Lookup proposal L9b; branch `feat/l9b-inflected-phrasal-verbs`)

## Context
English phrasal verbs are multiword headwords in the packs ("look up", "give up", 1,704 multiword verbs in en-core 2026.12.18). The English tokenizer merges a base-form phrase into one token by greedy longest match ("He decided to give up smoking" gives the token "give up"), but not an inflected one: "I looked up the word" gives "looked" and "up". Since SDK 0.10.0 (L9a) a tap on "looked" gives `look` (inflected form) and the adjective `looked`, but not `look up`, which is what the sentence means. Quick Lookup's golden sentence A-03 #5 is "I looked up the word in a dictionary." with the token "looked" and the expected lemma `look` (`inflectedForm`) within the first three candidates.

The data needed is already in the packs: the multiword headwords and, through `LexemeForm`, the lemma of an inflected verb ("looked" is a form of the verb `look`). No new data is needed.

## Options considered
- **Merge in the tokenizer:** rewrite the verb to its lemma while tokenizing, so that "looked up" becomes one token. The tap target is then the whole phrase, but `tokenize` would need lemma lookups (it is synchronous and has no repository), every app's token positions would change, and A-03 #5 would no longer find the token "looked".
- **Recognize the phrase in `lookupToken`** (chosen): tokens stay as they are; when a token is the verb or a particle of a phrasal verb in the surrounding text, the phrase is the first candidate and its span is returned.
- **A new `LookupMatchKind`** (for example `phrasalVerb`): clearer, but an exhaustive `switch` over `LookupMatchKind` (Quick Lookup has one) would no longer compile. The existing kind `multiword` already means "an expression containing the token".

## Decision
- New step 1b of `lookupToken`, English only, when step 1 (an enclosing multiword token) found nothing.
- **The verb** is the token's first word, or, when that word is a particle (`DefaultLookupEngine.englishParticles`: up, out, in, on, off, down, forward, to, of, ...), a word one or two words before it, with only particles or one object pronoun in between. A tap on another word inside the phrase ("care" in "took care of") does not look back; a tap on the verb finds it.
- **Its lemmas** are the verb lexemes having the word as a `LexemeForm` (the same reads as step 3, shared within one lookup, so a tap on a word adds no query unless the next or previous words can form a phrase). The base form counts only with a pronoun in between ("give it up"), since contiguous base forms are one token already.
- **The phrase** is a lemma followed by the next words of the clause (whitespace only between words, at most `maxWords` words), checked against the multiword headwords the SDK registered for English, longest first, and it must reach the tapped word.
- **One object pronoun** may stand between verb and particle (`englishObjectPronouns`: it, them, him, her, me, us, you, this, that, one): "picked it up" gives `pick up`. When several readings match, the one reaching furthest in the text wins, and on a tie the reading with the pronoun as object: "picked it up from the floor" is `pick up`, not the headword `pick it up` ("to go faster"); "looked it up" is `look up`, not the headword `look it`.
- **Candidates:** the phrase's verb lexemes only ("give up" is also an adjective, "pick up" a noun), with kind `multiword`, before the other candidates; the exact lemma and the inflected form follow as before (L9a).
- **`LookupResult.phrase`** (new, optional): the span of the surrounding text the multiword candidates belong to ("looked up", "picked it up"), also for an enclosing multiword token of step 1; null when the token is itself the whole expression. An app can highlight it. Additive: existing code is unaffected.

### Quick Lookup A-03 #5
"I looked up the word in a dictionary.": the token "looked" still exists; its candidates are `look up` (multiword), `look` (inflectedForm), `look` (noun, inflectedForm), so `look` with kind `inflectedForm` stays within the first three and A-03 #5 passes unchanged. The app may tighten the expectation to `look up` (`multiword`) as the first candidate.

## Not supported
- **A noun phrase between verb and particle** ("picked the book up"): only one object pronoun is allowed. Finding the end of a noun phrase needs parsing the packs do not support; the base verb is still returned.
- **A tap on a middle word that is not a particle** ("care" in "took care of"); the verb gives the phrase.
- **Other languages.** German separable verbs ("Ich rufe dich morgen an" → `anrufen`) are handled since ADR 0012 (`LookupMatchKind.separableVerb`); German multiword verbs with an inflected verb are not part of this change. Vietnamese and Chinese do not inflect. No other language has the data and the need, so the step stays English only.

## Measurements (2026-12-30, Windows desktop, packs 2026.12.18)
- Golden test on `knowledge_en-core_2026.12.18.sqlite` and `knowledge_de-core_2026.12.18.sqlite` (`lexicon_sdk/test/phrasal_verb_golden_test.dart`, run with `LKP_REAL_PACKS`): all 15 lines pass ("looked"/"up" → look up, "gave"/"up" → give up, "picked"/"up from" → pick up, "looked it up" → look up, "looking forward to", "took care of"; unchanged: "looked tired" → look, "give up" token → exactLemma, "children" → child, "Kinder" → Kind, "rufe" → anrufen).
- `lookupToken` p50 with `tool/lookup_bench.dart` (13 sentences, 72 words, 5 passes, 360 calls), alternating the code of `main` and of the branch: main 6.24, 6.86, 6.22 ms; branch 7.13, 8.09, 5.54 ms. Median 6.24 ms against 7.13 ms, within the run-to-run spread; p95 19 to 25 ms for both.

## Consequences
- Apps get the phrasal verb first without any change; `phrase` lets them highlight it.
- A phrase is only as good as the headwords: "ran out of" gives `run out` because en-core has no `run out of`.
- Free combinations can match a headword ("looked up and saw" gives `look up`, sense "to raise one's eyes"); the verb and the particle remain among the candidates.
