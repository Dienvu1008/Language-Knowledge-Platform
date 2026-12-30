# ADR 0019: No inflection forms for Vietnamese

Status: Proposed (Quick Lookup proposal L11; branch `fix/l11-vi-forms`). The dataset rebuilt with it is not chosen yet.

## Context
Vietnamese does not inflect, yet the Vietnamese packs of 2026.12.18 hold `inflection` LexemeForms (`tool/form_kind_report.dart`):

| Pack | alternativeSpelling | inflection | plural |
|---|---|---|---|
| vi-core 2026.12.18 | 2,195 | 2,371 | 0 |
| vi-ext 2026.12.18 | 3,042 | 2,377 | 4 |

The most frequent "forms" are classifiers: "cái" is a form of 476 vi-core lexemes, then "con" 330, "cây" 279, "chiếc" 182, "quả" 85, "trái" 78, "tấm" 58. "nhà" has the forms "cái", "căn", "ngôi", "toà" (and the alternative spelling "dà"). SDK 0.10.0 works around them for Vietnamese by language (`uninflectedLanguages`), but `getForms` still returns them to every app.

They come from two places in `KaikkiAdapter`, both through `_formKind`, which returns `inflection` for every tag it does not know:
1. The `forms` of an entry. The English edition's Vietnamese entries list their classifiers there with the tag `classifier` (4,370 items), plus `reduplication`, `diminutive`, `augmentative`, `lowercase` and `uppercase` (about 180).
2. Form-of senses of other entries: "đo đỏ" is a reduplication of "đỏ", so "đo đỏ" became a form of "đỏ" (90 such multi-word forms in vi-core, 149 in vi-ext, among them "áo quần" ← "quần áo").

## Options considered
- **Keep them under another kind** (a new `LexemeFormKind.classifier` or `collocation`): keeps the classifiers, which learners need ("con chó", "cái nhà"). But a classifier is not a form of the word, `findByForm` would still match "cái" to 919 lexemes unless every reader filters by kind, and SDK 0.10.0 reads an unknown kind as `lemma` (its fallback). A classifier is a relation between two words; it belongs with the word relations (proposal L6), not in `lexeme_form`.
- **Do not write them** (chosen).
- **Filter at read time only** (what 0.10.0 does): the data stays wrong for every other consumer.

## Decision
`KaikkiAdapter.formKindFor(lang, tags)` decides the kind of every form, from both places:
- A form tagged `classifier` (`notAFormTags`) is no form of the entry, in every language. Only Vietnamese entries have such tags in the current dumps.
- A language without inflection (`uninflectedLanguages`, Vietnamese) keeps only alternative spellings: tags `alternative` or `misspelling`, and the case variants `lowercase` and `uppercase` ("A" for "a"), all written as `alternativeSpelling`. Everything else (classifiers, reduplications, diminutives, plurals, untagged) is not written. Reduplicated words stay entries of their own.
- Other languages keep `_formKind` unchanged.

So the Vietnamese packs hold no `inflection`, `plural`, `comparative` or `superlative` form. No schema change, no new kind: rows are left out.

The classifiers are not lost: they stay in the Kaikki dumps, and the Kaikki data can give them to a later `classifier` word relation (L6).

### `uninflectedLanguages` stays
SDK 0.10.0 ignores Vietnamese inflection forms in search and reads them in lookup only when nothing else matched. With clean data the rule finds nothing to ignore, so it changes no result; it still protects the published 2026.12.18 packs, which apps (Quick Lookup) ship today. It stays, with unchanged behavior. It can go once no supported dataset has such forms (for example at 1.0.0), which would be a separate, announced change.

### Not changed: Chinese
zh-core 2026.12.18 has 2,002 `inflection` forms and zh-ext 3,764. They are variants rather than classifiers: erhua ("词儿" ← "词"), Traditional or variant characters ("視綫" ← "视线", "佔领" ← "占领"), case ("r" ← "R"). They help lookup ("词儿" finds "词"), and Chinese lookup always reads forms. Whether they should become `alternativeSpelling` is a separate question, left for a later proposal.

## Verification
- `import_pipeline/test/vietnamese_forms_test.dart`: `formKindFor` per language and over every subset of the tags seen on Vietnamese forms; the adapter on entries shaped like the 2026.12.18 data ("nhà" with its classifiers, "đo đỏ", "A"); a small release through the streaming pipeline with only alternative spellings in `lexeme_form`.
- `import_pipeline/tool/form_kind_report.dart`: counts forms by language and kind and exits 1 when a language without inflection has another kind. On 2026.12.18 it reports the table above and fails.
- The rebuilt dataset: filled in when it is built (counts before and after, `getForms` for "cái", "nhà", "học", `split_check`, `compare_packs` against 2026.12.18 for en, de and zh, opening with SDK 0.10.0).

## Consequences
- Vietnamese `getForms` returns spellings only; "cái", "nhà" and "học" are no forms of other words.
- English, German and Chinese packs are unchanged; `compare_packs` must show it on the rebuilt dataset.
- A dataset rebuild is needed for the fix to reach apps.
