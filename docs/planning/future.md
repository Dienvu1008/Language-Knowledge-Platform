# Future Tasks

Category: Future. These tasks are reserved, not scheduled. Each needs user approval of its design before implementation (Requirement 19.6). Common definition of done is in [README.md](README.md).

## FU-1 Grammar package

- **Identifier**: FU-1
- **Objective**: Add grammar rules, patterns, lessons, and exercises linked to lexical entries.
- **Scope**: New package populating the reserved `GRAMMAR_LINK` table. See [../grammar-integration.md](../grammar-integration.md), including the "interested in" + noun/gerund example.
- **Dependencies**: MVP-5, MVP-14.
- **Deliverables**: Grammar package, data model, import adapter, SDK capability.
- **Acceptance criteria**: No change to `lexicon_core` lexical entities. Capability reports unavailable when the package is absent.
- **Tests**: Reservation tests extended with real grammar rows; SDK availability tests.
- **Risks**: Curriculum scope growth; linking quality.
- **Definition of done**: Approved design and passing tests.
- **Requirements**: 15.1, 15.3, 15.6, 20.5

## FU-2 Media package

- **Identifier**: FU-2
- **Objective**: Attach images, audio, and video to lexical entries.
- **Scope**: New package populating `MEDIA_LINK` and `MEDIA_ASSET`.
- **Dependencies**: MVP-5, PM-2.
- **Deliverables**: Media package, storage and delivery plan.
- **Acceptance criteria**: Per-asset license and attribution recorded. Core search and lookup do not depend on media.
- **Tests**: Reservation tests with real rows; attribution display test.
- **Risks**: App size; licensing of media.
- **Definition of done**: Approved design and passing tests.
- **Requirements**: 15.2, 15.4, 20.5

## FU-3 Production pronunciation assessor

- **Identifier**: FU-3
- **Objective**: Provide scored pronunciation assessment.
- **Scope**: An implementation of `PronunciationAssessor`. ASR output remains text and language only.
- **Dependencies**: MVP-12, PM-4.
- **Deliverables**: Assessor adapter, consent handling, privacy review.
- **Acceptance criteria**: Scores come only from the assessor. Audio is handled under the consent and discard rules.
- **Tests**: Contract tests against the interface; consent tests.
- **Risks**: Accuracy for Vietnamese tones; privacy.
- **Definition of done**: Approved design and passing tests.
- **Requirements**: 10.3, 10.4, 10.6, 11.1 to 11.7

## FU-4 Additional language pairs

- **Identifier**: FU-4
- **Objective**: Add languages as data, plus optional `LanguageStrategy` implementations.
- **Scope**: Import runs for new pairs; per-language tokenizers and normalizers where needed. New languages ship as language packs (spec `.kiro/specs/language-packs/`, [ADR 0009](../adr/0009-language-packs.md)), so adding one does not rebuild the others.
- **Dependencies**: MVP-6, MVP-9.
- **Deliverables**: Datasets, strategies, license documentation per source.
- **Acceptance criteria**: No change to `lexicon_core` entities. Languages without a strategy fall back to the default Unicode strategy.
- **Tests**: Reservation test for a second language; strategy registry tests.
- **Risks**: Segmentation for languages without word spaces; licensing per source.
- **Definition of done**: Approved plan per language and passing tests.
- **Requirements**: 20.1, 20.2, 20.3, 4.11
