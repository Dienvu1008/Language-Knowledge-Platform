# ADR 0004: SM-2 behind an `SrsAlgorithm` interface

Status: Accepted (approved by the user at the architecture review gate, task 3)

## Context
Requirement 13 asks only for a spaced-repetition scheduling foundation. Scheduling must be deterministic, and a higher rating must never schedule a review earlier than a lower one.

## Options considered
1. SM-2 variant (Anki-style).
2. FSRS, which fits best with per-user review history and parameter training.
3. A fixed-interval ladder (Leitner boxes).
4. Hard-code one algorithm without an interface.

## Decision
Implement `Sm2Algorithm` behind `SrsAlgorithm { initial(); schedule(previous, rating, now); }`, injected into `LearningEngine`. SM-2 needs no training data and is O(1) per review. State is stored as opaque JSON with an `algorithm` discriminator in `FLASHCARD.algorithm_state_json`.

SM-2 rules: rating below 3 resets repetitions and sets interval to 1 day. Otherwise the interval is 1 day, then 6 days, then `interval * easeFactor`, with ease factor floored at 1.3.

## Consequences
- FSRS or another algorithm can be added later without a schema migration. Old rows keep their discriminator and old logic can still read them.
- `schedule` is a pure function, so it is easy to test (determinism, next time after now, monotonicity in rating).
- SM-2 is less accurate than FSRS for learners with long history. Accepted for the MVP.
- The monotonicity property must be checked against the final SM-2 ease-factor formula, since ease changes can interact with interval growth. This is covered by Property 40 in the design.
