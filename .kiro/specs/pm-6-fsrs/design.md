# Design Document: PM-6 FSRS scheduling

## Overview

This design adds `FsrsAlgorithm` (FSRS-6) and `SrsDispatcher` to `learning_engine`. It also
adds one optional field to `SrsState` and one optional parameter to `LexiconSdkBuilder`.
Nothing else in the public API changes, and the User_Database schema stays at its current
version.

The formulas follow `open-spaced-repetition/py-fsrs` (`fsrs/scheduler.py`, MIT). Its tests
supply the golden values used in verification. This design is a reimplementation from the
formulas, and no code is copied.

## Decisions

| # | Question | Options | Decision | Why |
|---|---|---|---|---|
| D1 | Where FSRS state lives in `SrsState` | (a) Add an optional `algorithmData` map, keeping the existing fields. (b) Make `SrsState` a sealed class with `Sm2State` and `FsrsState` subtypes. | **(a)** | (a) is additive, so it is a MINOR SDK change and old JSON parses unchanged. (b) is cleaner typing but breaks every consumer that constructs `SrsState`, which is a MAJOR change. `FsrsAlgorithm` gets typed access through a private `FsrsCardState` view. |
| D2 | `easeFactor` on FSRS states | (a) Write `0.0` and document it as SM-2 only. (b) Store Difficulty in it. | **(a)** | Reusing the field for a quantity with a different meaning and range would mislead readers. |
| D3 | Learning and relearning steps | (a) Steps in minutes, as in py-fsrs (1 min, 10 min; relearn 10 min). (b) Days only. | **(a), configurable; empty lists give (b)** | Matching the reference keeps the golden tests valid, and FSRS's same-day stability formula needs it. An app that wants days only passes empty lists. |
| D4 | Interval fuzz | (a) None. (b) Random, as in py-fsrs. (c) Deterministic, seeded from card id. | **(a)** | Platform Requirement 13.5 and Property 38 require a pure function. `schedule` has no card id, so (c) would need an interface change. Fuzz can come later as a separate wrapper. |
| D5 | 0 to 5 rating to FSRS grade | Fixed mapping | `0, 1, 2 -> Again`, `3 -> Hard`, `4 -> Good`, `5 -> Easy` | `isPass` already treats `q >= 3` as recall, so the mapping matches. The three failing ratings give identical results, which keeps Property 40. |
| D6 | Existing SM-2 cards when FSRS becomes the default | (a) Dispatch per card by discriminator. (b) Convert on the next review. (c) Replay review history on request. | **(a) by default, (c) as an explicit operation** | (a) changes no stored data. (c) is exact under FSRS because `review_history` keeps every rating and timestamp. (b) would need an approximate SM-2 to FSRS formula. |
| D7 | Elapsed days | Whole days, `floor((now - lastReview) / 1 day)`, at least 0 | As in py-fsrs (`timedelta.days`) | Keeps the golden values exact. A `now` before `lastReview` counts as 0 days, which takes the same-day branch. |

## Architecture

```mermaid
graph LR
  LS[LexiconSdkBuilder] -->|srsAlgorithm, default SM-2| DLE[DefaultLearningEngine]
  DLE --> FS[FlashcardService]
  FS -->|SrsAlgorithm| DISP[SrsDispatcher]
  DISP -->|"'sm2'"| SM2[Sm2Algorithm]
  DISP -->|"'fsrs'"| FSRS[FsrsAlgorithm]
  FS -->|rescheduleFromHistory| FSRS
```

`FlashcardService` keeps a single `SrsAlgorithm srs`. When the SDK builder is given FSRS, it
injects `SrsDispatcher(defaultAlgorithm: FsrsAlgorithm(), others: [Sm2Algorithm()])`. When it is
not, it injects `Sm2Algorithm()` exactly as today.

## Components and interfaces

### `SrsState` (changed, additive)

```dart
class SrsState {
  const SrsState({
    required this.algorithm,
    required this.repetitions,
    required this.easeFactor,      // SM-2 only; other algorithms write 0.0
    required this.intervalDays,
    this.nextReviewAt,
    this.algorithmData = const {}, // NEW: algorithm-specific fields, JSON-safe values
  });
  final Map<String, Object?> algorithmData;
}
```

- `toJson` writes `algorithmData` only when it is not empty, so SM-2 JSON stays byte-identical
  to MVP output.
- `fromJson` treats a missing `algorithmData` as `{}`. It rejects a value that is not a map
  with the existing `FormatException`.
- `==` and `hashCode` compare `algorithmData` deeply (`DeepCollectionEquality` from
  `package:collection`, which is already a transitive dependency and becomes direct).

### `FsrsAlgorithm` (new)

```dart
class FsrsAlgorithm implements SrsAlgorithm {
  FsrsAlgorithm({
    List<double> parameters = defaultParameters, // 21 values, FSRS-6
    double desiredRetention = 0.9,
    List<Duration> learningSteps = const [Duration(minutes: 1), Duration(minutes: 10)],
    List<Duration> relearningSteps = const [Duration(minutes: 10)],
    int maximumIntervalDays = 36500,
  });
  static const String id = 'fsrs';
  static const List<double> defaultParameters = [/* w0..w20 from py-fsrs */];

  @override SrsState initial();
  @override SrsState schedule(SrsState previous, ReviewRating rating, DateTime now);
}

enum FsrsGrade { again, hard, good, easy }
FsrsGrade fsrsGradeOf(ReviewRating r);   // D5
ReviewRating reviewRatingOf(FsrsGrade g); // again->blackout... see below
```

`reviewRatingOf` maps Again to `incorrect` (1), Hard to `hard` (3), Good to `good` (4) and Easy
to `easy` (5). Converting a grade to a rating and back returns the same grade.

`algorithmData` keys for FSRS states:

| Key | Type | Meaning |
|---|---|---|
| `phase` | `"learning"`, `"review"`, `"relearning"` | Card_Phase |
| `step` | int or null | Index into the current step list; null in review |
| `stability` | double or null | S; null before the first review |
| `difficulty` | double or null | D; null before the first review |
| `lastReview` | ISO-8601 UTC string or null | Time of the last review |

The SM-2 fields carry these values in FSRS states. `repetitions` counts reviews, `intervalDays`
holds the scheduled interval in whole days (0 for step intervals), and `easeFactor` is 0.0.

#### Formulas (FSRS-6, `w` = parameters, `G` = grade 1 to 4)

- `DECAY = -w[20]`, `FACTOR = 0.9^(1/DECAY) - 1`
- `R(t, S) = (1 + FACTOR * t / S)^DECAY`
- `S0(G) = max(w[G-1], 0.001)`
- `D0(G) = w[4] - e^(w[5] * (G - 1)) + 1`, clamped to [1, 10] for new cards
- `D'(D, G)`: `delta = -w[6] * (G - 3)`, `D2 = D + (10 - D) * delta / 9`, then
  `w[7] * D0(4) + (1 - w[7]) * D2` with an unclamped `D0(4)`, clamped to [1, 10]
- Recall: `S' = S * (1 + e^w[8] * (11 - D) * S^-w[9] * (e^((1 - R) * w[10]) - 1) * hard * easy)`,
  where `hard = w[15]` for Hard and 1 otherwise, and `easy = w[16]` for Easy and 1 otherwise
- Forget: `S' = min(w[11] * D^-w[12] * ((S + 1)^w[13] - 1) * e^((1 - R) * w[14]), S / e^(w[17] * w[18]))`
- Same day (`elapsed < 1`): `S' = S * max(e^(w[17] * (G - 3 + w[18])) * S^-w[19], 1 if G >= 2)`
- Interval: `round(S / FACTOR * (desiredRetention^(1/DECAY) - 1))`, clamped to
  [1, maximumIntervalDays]
- S is always floored at 0.001.

The phase transitions copy `Scheduler.review_card` in py-fsrs:

- **Learning or relearning, at a step:**
  - Again goes to step 0.
  - Hard stays on the same step. At step 0 it waits `(steps[0] + steps[1]) / 2`, or
    `steps[0] * 1.5` when there is only one step.
  - Good moves to the next step, or to review after the last step.
  - Easy goes to review.
- **Review:** Again goes to relearning step 0 when relearning steps exist. Any other grade gives
  a day-based interval.
- **Step list shorter than the card's step** (after a configuration change): Hard, Good and
  Easy go straight to review.

`nextReviewAt = now.toUtc() + interval`. Every interval is at least 1 minute (the shortest
step) or 1 day, so it is strictly after `now`.

### `SrsDispatcher` (new)

```dart
class SrsDispatcher implements SrsAlgorithm {
  SrsDispatcher({required SrsAlgorithm defaultAlgorithm, List<SrsAlgorithm> others = const []});
  SrsState initial() => defaultAlgorithm.initial();
  SrsState schedule(SrsState previous, ReviewRating rating, DateTime now);
  // Looks up the algorithm by `previous.algorithm`. An unknown id throws ArgumentError,
  // which FlashcardService already turns into ValidationError.
}
```

The dispatcher finds an algorithm's id from the discriminator of its `initial()` state, so the
`SrsAlgorithm` interface needs no new member.

### `FlashcardService.rescheduleFromHistory` (new, Requirement 5.5)

```dart
Future<Result<Flashcard, LkpError>> rescheduleFromHistory(
    StableId flashcardId, FsrsAlgorithm fsrs);
```

The method reads the card's `review_history` rows ordered by `reviewed_at, id`. It starts from
`fsrs.initial()` and applies `fsrs.schedule(state, ReviewRating.fromValue(row.rating),
row.reviewedAt)` for each row. It then writes the final state and `nextReviewTime` in one
transaction. A card with no history gets `fsrs.initial()` and stays due immediately. Any
failure returns a `Result` failure and writes nothing. The method adds no review history rows.

The method is exposed through `LearningEngine` and `SdkLearning` as a MINOR addition.

### `LexiconSdkBuilder` (changed, additive)

```dart
LexiconSdkBuilder withSrsAlgorithm(SrsAlgorithmChoice choice); // sm2 (default) | fsrs
enum SrsAlgorithmChoice { sm2, fsrs }
```

With `fsrs`, the builder injects the dispatcher described above. FSRS parameters stay at their
defaults in this task. Exposing custom parameters through the SDK waits for the optimizer task.

## Data model

There is no schema change. `FLASHCARD.algorithm_state_json` holds the new JSON, and
`FLASHCARD.next_review_time` keeps driving due filtering, so Property 39 holds for FSRS cards
with no change to the query.

FSRS state example:

```json
{"algorithm":"fsrs","repetitions":3,"easeFactor":0.0,"intervalDays":11,
 "nextReviewAt":"2022-12-12T12:30:00.000Z",
 "algorithmData":{"phase":"review","step":null,"stability":10.98,"difficulty":5.28,
                  "lastReview":"2022-12-01T12:30:00.000Z"}}
```

The numbers in this example are illustrative.

## Correctness properties

The tests use `package:glados` with at least 100 runs, and each carries the comment
`// Feature: pm-6-fsrs, Property N: <title>`.

| # | Property | Requirements |
|---|---|---|
| F1 | Purity: the same `(state, rating, now)` gives equal states on repeated calls and across two instances with the same configuration | 3.1 |
| F2 | `nextReviewAt` is strictly after `now` for every reachable state and rating | 3.2 |
| F3 | A higher `ReviewRating` never schedules earlier, over states reached by random rating sequences | 3.3 |
| F4 | A higher desired retention never gives a longer day-based interval | 3.4 |
| F5 | Bounds: D in [1, 10], S >= 0.001, and day intervals in [1, max] for random parameter sets within the reference bounds | 1.7 |
| F6 | `SrsState.fromJson(s.toJson()) == s` for FSRS and SM-2 states, and MVP SM-2 JSON parses unchanged | 4.1, 4.2 |
| F7 | The dispatcher with an FSRS default gives the same result as `Sm2Algorithm` on SM-2 states | 5.2 |
| F8 | Replaying a history through `rescheduleFromHistory` equals folding `schedule` over the same ratings and times | 5.5 |

The platform's Properties 38, 39 and 40 are also run with `FsrsAlgorithm` through a shared
helper parameterized by algorithm. This is the same code path, not a copy.

## Error handling

| Case | Result |
|---|---|
| Bad parameters or retention passed to the constructor | `ArgumentError` at construction, a programming error that never reaches `Result` |
| State from another algorithm passed to `FsrsAlgorithm.schedule` | `ArgumentError`, which `FlashcardService` turns into `ValidationError` |
| Unknown discriminator in the dispatcher | Same as the previous row |
| `algorithmData` missing keys or with wrong types | `FormatException`, which `FlashcardService` turns into `ValidationError` |
| `rescheduleFromHistory` on an unknown card | `NotFoundError` |

## Testing strategy

- **Golden tests:**
  - With default parameters (fuzz does not exist here; py-fsrs ran with
    `enable_fuzzing=False`) and the rating sequence Good×6, Again×2,
    Good×5 from py-fsrs `test_review_card`, the day intervals must be
    `[0, 2, 11, 46, 163, 498, 0, 0, 2, 4, 7, 12, 21]`.
  - The memo-state case (Again, Good×5 at offsets 0, 0, 1, 3, 8, 21 days) must give
    S ≈ 53.62691 and D ≈ 6.3574867 within 1e-4.
  - Ten Easy reviews must give D = 1.0.
  - The tests cite the py-fsrs version the values come from.
- **Unit tests:** the rating mapping, parameter validation messages, empty step lists, a step
  list shortened after a config change, `now` before `lastReview`, and JSON with missing or
  mistyped `algorithmData`.
- **Property tests:** F1 to F8, plus the platform's Properties 38, 39 and 40 on FSRS.
- **Integration tests:** `FlashcardService` with the dispatcher on a real in-memory
  User_Database, covering a mixed deck of SM-2 and FSRS cards, the due query, and
  `rescheduleFromHistory` writing nothing on failure. There is also an SDK test that the
  default builder still uses SM-2.
- **Regression:** every existing SM-2 test runs unchanged.

## Documentation

- `docs/learning-engine.md`: FSRS, the dispatcher, rating mapping and migration path.
- `docs/adr/0007-fsrs-alongside-sm2.md`: D1, D4 and D6.
- `docs/planning/post-mvp.md`: PM-6 links to this spec.
- `docs/implementation-status.md`: a PM-6 section with evidence.
- SDK changelog: a MINOR entry for `SrsState.algorithmData`, `withSrsAlgorithm(...)` and
  `rescheduleFromHistory`.
