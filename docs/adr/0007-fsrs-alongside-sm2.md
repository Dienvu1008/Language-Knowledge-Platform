# ADR 0007: FSRS alongside SM-2

Status: Accepted (approved by the user with the PM-6 design, 2026-12-10)

## Context
PM-6 adds FSRS as a second `SrsAlgorithm` (ADR 0004). FSRS-6 keeps per-card Stability, Difficulty, a phase (learning, review, relearning), a step index and the last review time. The MVP's `SrsState` has SM-2 fields only. Existing User_Databases hold SM-2 cards that must keep working. Scheduling must stay a pure function of state, rating and time (Requirement 13.5).

Spec: `.kiro/specs/pm-6-fsrs/`. Reference: `open-spaced-repetition/py-fsrs` (MIT), reimplemented from its formulas.

## Options considered
For FSRS state:
1. Add an optional `algorithmData` map to `SrsState` (additive).
2. Split `SrsState` into a sealed hierarchy (`Sm2State`, `FsrsState`), which breaks every consumer that constructs `SrsState`.

For interval fuzz:
1. None.
2. Random fuzz as in py-fsrs.
3. Deterministic fuzz seeded from the card id, which needs the id in `schedule`.

For existing SM-2 cards:
1. Dispatch each card by its stored discriminator.
2. Convert on the next review with an approximate SM-2 to FSRS formula.
3. Replay the card's review history through FSRS on request.

## Decision
- FSRS state goes in `SrsState.algorithmData`. It is written to JSON only when not empty, so SM-2 JSON is unchanged. FSRS states write `easeFactor: 0.0`.
- There is no fuzz, so `schedule` stays pure.
- `SrsDispatcher` routes each card by discriminator, and new cards use the configured default. `rescheduleFromHistory` converts a card exactly by replaying `REVIEW_HISTORY`, and runs only when the app asks for it.
- Learning and relearning steps are in minutes as in py-fsrs (defaults 1 and 10 minutes, relearning 10 minutes). Steps are limited to (0, 12 hours] and must be non-decreasing, which keeps Property 40. Empty lists give day-only scheduling.
- The 0 to 5 `ReviewRating` maps to FSRS grades as 0 to 2 Again, 3 Hard, 4 Good, 5 Easy.
- The SDK default stays SM-2. `LexiconSdkBuilder.withSrsAlgorithm(SrsAlgorithmChoice.fsrs)` opts in.

## Consequences
- No User_Database migration is needed, and the SDK change is MINOR.
- Mixed decks work. An SM-2 card stays SM-2 until `rescheduleFromHistory` converts it.
- With FSRS, new and lapsed cards come back within the same day. Apps that show "due today" counts should expect this.
- Cards reviewed together are due together, because there is no fuzz.
- `algorithmData` is untyped at the `SrsState` level. `FsrsAlgorithm` validates it and reports problems as `FormatException`, which the flashcard service turns into `ValidationError`.
- Training FSRS parameters from a user's history (the optimizer) is not included. The parameters are the FSRS-6 defaults unless an app passes its own to `FsrsAlgorithm`.
