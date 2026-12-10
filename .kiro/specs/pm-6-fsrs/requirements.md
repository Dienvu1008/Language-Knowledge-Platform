# Requirements Document: PM-6 FSRS scheduling

## Introduction

This feature adds FSRS (Free Spaced Repetition Scheduler) as a second `SrsAlgorithm` in
`learning_engine`, next to the MVP's SM-2. It implements post-MVP task PM-6 in
`docs/planning/post-mvp.md`.

The MVP prepared for this. `SrsAlgorithm` is an interface. `FLASHCARD.algorithm_state_json`
stores the state as JSON with an `algorithm` discriminator. Platform Requirement 13 (2, 5, 6)
and Requirement 20.5 still apply. "Platform Requirement N" below refers to
`.kiro/specs/language-knowledge-platform/requirements.md`.

The target is FSRS-6 with 21 parameters, matching the reference implementation
`open-spaced-repetition/py-fsrs` (MIT license). This spec reimplements the published formulas
in Dart and copies no code.

Out of scope:
- The FSRS optimizer, which trains parameters from a user's review history.
- Random interval fuzz.
- UI changes in `reference_client` beyond what tests need.
- Changing the User_Database schema.

## Glossary

- **FSRS**: The scheduling algorithm defined by the open-spaced-repetition project. It models
  each card's memory with Stability, Difficulty and Retrievability.
- **Stability (S)**: The interval in days at which the predicted recall probability falls to 90%.
- **Difficulty (D)**: A value in [1, 10] describing how hard a card is to raise in Stability.
- **Retrievability (R)**: The predicted recall probability at a given time. It is computed from S
  and the days elapsed since the last review.
- **Desired_Retention**: The target R at which a card falls due. It must be in (0, 1). The
  default is 0.9.
- **FSRS_Grade**: The FSRS rating, one of Again (1), Hard (2), Good (3) and Easy (4).
- **Card_Phase**: The FSRS card state: learning, review or relearning.
- **Learning_Steps / Relearning_Steps**: Short intervals (minutes) used before a new or lapsed
  card returns to day-based review.
- **SRS_Dispatcher**: An `SrsAlgorithm` that routes each card to the algorithm named by its
  state's discriminator and uses a default algorithm for new cards.
- **Parameter_Set**: The 21 FSRS weights `w[0..20]`.

## Requirements

### Requirement 1: FSRS algorithm

**User Story:** As a learner, I want my flashcards scheduled by FSRS, so that reviews are spaced
by a model of my memory instead of a fixed ease factor.

#### Acceptance Criteria

1. THE Learning_Engine SHALL provide an `FsrsAlgorithm` that implements the existing
   `SrsAlgorithm` interface, with no change to that interface.
2. THE `FsrsAlgorithm` SHALL compute Stability, Difficulty, Retrievability and the next interval
   with the FSRS-6 formulas of the reference implementation `py-fsrs`.
3. THE `FsrsAlgorithm` SHALL use the FSRS-6 default Parameter_Set unless a different
   Parameter_Set is passed to its constructor.
4. WHEN a Parameter_Set whose length is not 21, or whose values fall outside the reference
   bounds, is passed, THE `FsrsAlgorithm` constructor SHALL reject it with an `ArgumentError`
   naming every offending index.
5. THE `FsrsAlgorithm` SHALL accept Desired_Retention (default 0.9) and a maximum interval in
   days (default 36,500) as constructor parameters, and SHALL reject a Desired_Retention outside
   (0, 1).
6. THE `FsrsAlgorithm` SHALL support Learning_Steps (default 1 minute and 10 minutes) and
   Relearning_Steps (default 10 minutes), and SHALL schedule day-based review only, with no
   steps, when both lists are empty.
7. THE `FsrsAlgorithm` SHALL keep Difficulty in [1, 10], keep Stability at or above 0.001, and
   keep every day-based interval between 1 day and the maximum interval.
8. WHEN `schedule` receives a state whose discriminator is not `fsrs`, THE `FsrsAlgorithm` SHALL
   throw `ArgumentError`, as `Sm2Algorithm` does for non-SM-2 states.

### Requirement 2: Ratings

**User Story:** As an app developer, I want the existing 0 to 5 `ReviewRating` to keep working
with FSRS, so that switching algorithms does not change my review UI.

#### Acceptance Criteria

1. THE `FsrsAlgorithm` SHALL map `ReviewRating` to FSRS_Grade as follows: `blackout`,
   `incorrect` and `almost` (0 to 2) to Again, `hard` (3) to Hard, `good` (4) to Good, and
   `easy` (5) to Easy.
2. THE mapping SHALL be exposed as a public function so that an app can show four FSRS buttons
   and convert them back to a `ReviewRating`.
3. THE `ReviewRating` enum SHALL remain unchanged.

### Requirement 3: Purity and ordering (Platform Requirement 13.2, 13.5, 13.6)

**User Story:** As a maintainer, I want FSRS to keep the guarantees SM-2 has, so that the
existing property tests also apply to FSRS.

#### Acceptance Criteria

1. THE `FsrsAlgorithm` SHALL compute the next state from the previous state, the rating and the
   `now` argument only. It SHALL read no clock and no random source.
2. THE `FsrsAlgorithm` SHALL produce a `nextReviewAt` strictly after `now` for every input.
3. WHEN a higher `ReviewRating` is applied to the same prior state at the same `now`, THE
   `FsrsAlgorithm` SHALL schedule the next review no earlier than for the lower rating.
4. WHEN Desired_Retention is raised and all other inputs stay the same, THE `FsrsAlgorithm` SHALL
   schedule the next day-based review no later than before.

### Requirement 4: State storage

**User Story:** As a maintainer, I want FSRS state to fit in the existing `algorithm_state_json`
column, so that no User_Database migration is needed.

#### Acceptance Criteria

1. THE `SrsState` SHALL store FSRS-specific fields (Stability, Difficulty, Card_Phase, step and
   last review time) in a JSON object, so that an FSRS state survives a `toJson` and `fromJson`
   round trip unchanged.
2. THE `SrsState` JSON format SHALL stay readable for SM-2 states written by the MVP, including
   states that lack the new field.
3. THE change to `SrsState` SHALL be additive (a MINOR SDK change under `docs/sdk-design.md`).
4. THE User_Database schema version SHALL remain unchanged.

### Requirement 5: Mixed decks and algorithm selection

**User Story:** As a learner with SM-2 cards, I want to switch to FSRS without losing my review
schedule.

#### Acceptance Criteria

1. THE Learning_Engine SHALL provide an SRS_Dispatcher that schedules a card with the algorithm
   named in the card's stored discriminator, and that creates new cards with a configured
   default algorithm.
2. WHEN the default algorithm is FSRS, THE SRS_Dispatcher SHALL keep scheduling existing SM-2
   cards with SM-2 and give the same results as `Sm2Algorithm`.
3. WHEN a stored discriminator names no registered algorithm, THE `submitReview` operation SHALL
   return the existing `ValidationError` and SHALL leave the card unchanged.
4. THE `LexiconSdkBuilder` SHALL accept an optional SRS algorithm choice. The default SHALL stay
   SM-2, so that existing consumers see no behavior change.
5. WHERE the app requests it, THE Learning_Engine SHALL convert a card to FSRS by replaying its
   stored review history through `FsrsAlgorithm`. Ratings are mapped as in Requirement 2 and
   replayed in the order they were reviewed. The result SHALL be written only when the replay
   succeeds for every row.

### Requirement 6: Verification

**User Story:** As a maintainer, I want the FSRS port checked against the reference
implementation, so that the numbers match what FSRS users expect.

#### Acceptance Criteria

1. THE test suite SHALL include golden tests whose expected intervals come from `py-fsrs` with
   fuzzing disabled, cited with the `py-fsrs` version they were taken from.
2. THE test suite SHALL run the Property 38 (purity), Property 39 (due filtering) and
   Property 40 (rating monotonicity) checks of the platform spec against `FsrsAlgorithm`, with at
   least 100 iterations each.
3. THE test suite SHALL include property tests for the bounds in Requirement 1.7, the JSON round
   trip in Requirement 4.1 and the retention ordering in Requirement 3.4.
4. THE existing SM-2 tests SHALL pass unchanged.
5. WHEN the feature is complete, `docs/implementation-status.md` SHALL record PM-6 with its test
   evidence and a CI run link.
