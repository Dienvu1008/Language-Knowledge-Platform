# Post-MVP Tasks

Category: Post-MVP. Each task must be approved before implementation if it affects compatibility, data integrity, licensing, or product direction (Requirement 19.6). Common definition of done is in [README.md](README.md).

## PM-1 Tatoeba adapter

- **Spec**: `.kiro/specs/pm-1-tatoeba/` (approved 2026-12-10, decisions T1 to T6 and D1 to D8); decision record [ADR 0008](../adr/0008-tatoeba-example-sentences.md). The approved design adds a publish-time link step, a per-record license override and two release tables; the stage order is unchanged.
- **Identifier**: PM-1
- **Objective**: Add example sentences from Tatoeba.
- **Scope**: An `ImportAdapter` for Tatoeba with attribution per sentence. No pipeline stage changes.
- **Dependencies**: MVP-6, license assessment of Tatoeba.
- **Deliverables**: Adapter, fixture test, updated licensing document.
- **Acceptance criteria**: Every sentence has a Provenance_Record with license and attribution. Source is refused if documentation is incomplete.
- **Tests**: Fixture import; license-gate test.
- **Risks**: Sentence quality; per-sentence author attribution volume.
- **Definition of done**: Release built with the new source and manifest counts correct.
- **Requirements**: 4.2, 4.10, 4.11, 4.13

## PM-2 Wikimedia Commons audio adapter

- **Spec**: `.kiro/specs/pm-2-audio/` (approved 2026-12-17, decisions D1 to D10): Commons file names from the Kaikki sounds, per-file license from the Commons API, MP3 recordings of core Words in optional `<lang>-audio` packs.
- **Identifier**: PM-2
- **Objective**: Link pronunciation audio from Wikimedia Commons.
- **Scope**: Adapter producing `Pronunciation` audio references and `MEDIA_ASSET` rows.
- **Dependencies**: MVP-6, MVP-12.
- **Deliverables**: Adapter, attribution handling, TTS chain use of local assets.
- **Acceptance criteria**: Audio per-file license captured. Local asset is first in the TTS chain.
- **Tests**: Fixture import; TTS fallback test with an asset present.
- **Risks**: Per-file license variance; storage size.
- **Definition of done**: Audio plays offline from a bundled asset.
- **Requirements**: 4.2, 9.2, 15.2

## PM-3 Wikidata Lexemes adapter

- **Identifier**: PM-3
- **Objective**: Populate word relations from Wikidata Lexemes.
- **Scope**: Adapter mapping to `WordRelation` types.
- **Dependencies**: MVP-6.
- **Deliverables**: Adapter and tests.
- **Acceptance criteria**: Relations carry provenance; unsupported relation types are reported.
- **Tests**: Fixture import.
- **Risks**: Sparse Vietnamese coverage.
- **Definition of done**: Release includes relations with provenance.
- **Requirements**: 1.9, 4.2, 4.3

## PM-4 Cloud TTS and ASR providers

- **Identifier**: PM-4
- **Objective**: Provide optional cloud providers behind existing interfaces.
- **Scope**: Provider adapters and a consent flow in the client.
- **Dependencies**: MVP-12.
- **Deliverables**: Adapters, consent UI hooks.
- **Acceptance criteria**: No audio or text leaves the device without a recorded consent for that provider. Withdrawal stops use.
- **Tests**: Consent gating tests; provider selection tests.
- **Risks**: Privacy exposure; provider cost and terms.
- **Definition of done**: Interfaces unchanged and tests pass.
- **Requirements**: 9.4, 10.5, 11.1 to 11.7

## PM-5 First production AI provider adapter

- **Identifier**: PM-5
- **Objective**: Offer AI-generated content through the adapter contract.
- **Scope**: One provider adapter, JSON schemas for outputs.
- **Dependencies**: MVP-13.
- **Deliverables**: Adapter, schemas, UI labeling of AI content.
- **Acceptance criteria**: Output is schema validated, labeled AI-generated and unverified, never written to the Knowledge_Database without human verification.
- **Tests**: Schema gate and isolation tests.
- **Risks**: Hallucinated content; consent and cost.
- **Definition of done**: Core capabilities work with the provider disabled.
- **Requirements**: 2.6, 14.1 to 14.10

## PM-6 FSRS algorithm

- **Spec**: `.kiro/specs/pm-6-fsrs/` (requirements, design and tasks, approved 2026-12-10); decision record [ADR 0007](../adr/0007-fsrs-alongside-sm2.md)
- **Identifier**: PM-6
- **Objective**: Offer FSRS as an alternative `SrsAlgorithm`.
- **Scope**: A new implementation selected through the discriminator in stored state.
- **Dependencies**: MVP-11.
- **Deliverables**: Algorithm, state migration notes.
- **Acceptance criteria**: SM-2 cards keep working. No change to Learning_Engine interfaces.
- **Tests**: Purity and monotonicity properties applied to FSRS.
- **Risks**: Parameter tuning; mixed-algorithm decks.
- **Definition of done**: Both algorithms pass the shared property suite.
- **Requirements**: 13.2, 13.5, 13.6, 20.5

## PM-7 Sync

- **Identifier**: PM-7
- **Objective**: Synchronize User_Database records across devices.
- **Scope**: Sync protocol using the existing `id` and `last_modified` columns.
- **Dependencies**: MVP-5, MVP-11.
- **Deliverables**: Design for approval, then implementation.
- **Acceptance criteria**: No schema change to existing writable tables beyond additive columns. Conflict policy documented.
- **Tests**: Conflict and merge tests.
- **Risks**: Data integrity under conflicts; privacy.
- **Definition of done**: User approves the design before implementation.
- **Requirements**: 20.6, 20.7, 19.6
