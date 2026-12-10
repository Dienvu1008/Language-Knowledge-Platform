# ADR 0008: Tatoeba example sentences

Status: Accepted (decisions T1 to T6 and D1 to D8 approved by the user, 2026-12-10)

## Context
PM-1 adds English-Vietnamese sentence pairs from Tatoeba. Tatoeba sentences have no headword, so they must be linked to lexemes from other sources. The MVP pipeline only resolves references inside one source.

Each sentence also has its own contributor, and its license is either CC BY 2.0 FR or CC0. The MVP fixes one license per source.

The release schema has no place for sentence translations, since `translation` links only to senses and lexemes.

Spec: `.kiro/specs/pm-1-tatoeba/`.

## Options considered
- **Linking:**
  1. A publish-time link step over final lexemes.
  2. Full-text search on sentences at query time.
  3. Using the `lexicon_interactive_text` tokenizers in the pipeline, which the layering rules forbid.
- **Storage:**
  1. Many-to-many `example_link` and `example_translation` tables.
  2. Duplicating each sentence as one `example_sentence` row per lexeme.
- **License:**
  1. Optional per-record overrides on `RawRecord`.
  2. One source per license class, which cannot name contributors.
- **Version:**
  1. Bump Drift's `schemaVersion`.
  2. Keep it at 1 and add a separate `formatVersion`.

## Decision
- **Link step.** A shared `ExampleLinker` runs in both publishers after records are copied and lexemes merged, and before FTS and counts. The stage order is unchanged.
  - Tokens come from `DefaultUnicodeStrategy`. Matching is greedy longest-match over at most 6 tokens against the release's lemmas: exact lemma first, then lemmas lowercased in Dart.
  - Each lexeme keeps at most `sentenceCap` (default 5) sentences per source. Sentences of 4 to 20 tokens come first, then fewer tokens, then lower Tatoeba id. The link stores its rank.
  - Corpus sentences that receive no link are deleted with their source records and translations.
  - `checkReleaseIntegrity` then verifies the new tables.
- **New record types.** `corpusSentence` and `sentenceTranslation` are pipeline-only. They are validated by the same Validate stage, and their references resolve within the Tatoeba source.
- **Tables.** `example_link (example_id, lexeme_id, rank)` and `example_translation (example_id, translation_example_id)`. A translation is itself an example sentence with its own source record.
- **Per-record license.** `RawRecord.licenseId` and `attributionText` replace the source's license only when both are non-blank. A half-override excludes the record. The source must still pass the license gate.
  - The applied values are copied into `_licenseId` and `_attributionText` fields, so the content fingerprint and update history see a change.
  - Records without an override keep their exact fingerprints.
- **Version.** `KnowledgeDatabase.schemaVersion` (the file's `user_version`) stays 1, and the manifest gains `formatVersion: 2`. Readers detect the new tables by name.
- **Reading.**
  - `ExampleRepository.getByLexeme` returns a lexeme's own examples, then its linked sentences by rank, as `ExampleSentence(lexemeId: <lexeme>)`.
  - `getTranslations` returns paired sentences.
  - The SDK adds `getExamplesOfLexeme` and `getTranslationsOfExample`.
  - The Reference_Client shows an Examples section with each sentence's translation and credit.

## Consequences
- Drift migrates nothing, so both SDK versions open both release formats. Older SDKs ignore the new tables.
- No inflected-form matching yet ("ran" does not link to "run"), because the release has no lexeme forms.
- Linking uses lexeme-level links only. A sentence is not tied to a particular sense.
- A Vietnamese or English sentence that matches no lemma is dropped together with its pair's translation rows. The other sentence of the pair stays if it matched.
- Function words such as "I" and "tôi" also receive up to `sentenceCap` sentences.
- Implementers of `ExampleRepository` outside the repository must add `getTranslations`. That is allowed in a pre-1.0 MINOR release.
- The release combines CC BY-SA 4.0 (Wiktionary), CC BY 2.0 FR and CC0 (Tatoeba). Every record keeps its own license and attribution in `source_record`.
