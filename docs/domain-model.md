# Domain Model

Defined in `lexicon_core` (pure Dart, no Flutter, no dependency on other Platform packages).

## Entities
- `Language`: identified by a BCP 47 `LanguageCode`.
- `Lexeme`: a headword (lemma) in one language, with part of speech. Owns zero or more `WordSense`s and `LexemeForm`s.
- `LexemeForm`: an inflected or variant form of a lexeme, with a `kind` (lemma, plural, past tense, and so on).
- `WordSense`: one meaning of a lexeme, with a definition, definition language and order.
- `Translation`: target-language text. Linked to a `WordSense` when the source identifies the sense, otherwise to the `Lexeme` with `senseUnknown = true`. Exactly one of the two links is non-null.
- `Pronunciation`: IPA, region and optional audio asset reference, attached to a lexeme or form.
- `ExampleSentence`: text in a language, attached to a sense or lexeme.
- `WordRelation`: typed link between two lexemes (synonym, antonym, and so on).
- `SourceRecord` / `ProvenanceRecord`: source name, license id, attribution text, language code, import timestamp, dataset version, `VerificationStatus`, `ContentOrigin`.
- `MediaAsset`: media type, license id, attribution text, source reference. Media is optional on every Lexeme and WordSense.

## Value types
`LanguageCode` (validated BCP 47 wrapper) and `StableId` (deterministic identifier derived from source adapter name and source record key).

## Provenance and verification
Every authoritative entity carries a provenance record. `ContentOrigin` is one of imported, human-authored or AI-generated. `VerificationStatus` is one of unverified, human-verified, or similar. A constructor rule keeps AI-generated records at a status other than human-verified until a human reviews them.

## Per-language behavior
`LanguageStrategy` (`tokenize`, `normalize`) is resolved from a `LanguageStrategyRegistry` by `LanguageCode`. When none is registered, `DefaultUnicodeStrategy` applies.

## Repository interfaces
`LexemeRepository`, `WordSenseRepository`, `TranslationRepository`, `PronunciationRepository`, `ExampleRepository`, `WordRelationRepository`. They are interfaces only. `lexicon_data` implements them and maps Drift rows to core entities, so no Drift type crosses the core boundary.
