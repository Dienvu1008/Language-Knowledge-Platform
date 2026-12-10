# Learning Engine

Package: `learning_engine` (depends on `lexicon_core`, `lexicon_data`). It handles only `StableId` values and `lexicon_core` entities, never Knowledge_Database table types.

```dart
abstract class LearningEngine {
  Future<void> saveWordSense(StableId wordSenseId);
  Future<void> removeSavedItem(StableId savedItemId);
  Future<Collection> createCollection(String name);
  Future<void> addToCollection(StableId savedItemId, StableId collectionId);
  Future<ReviewSession> startReviewSession(DateTime now);
  Future<void> submitReview(StableId flashcardId, ReviewRating rating, DateTime now);
  Future<LookupHistoryPage> getLookupHistory();
  Future<Uint8List> exportBackup();
  Future<void> restoreBackup(Uint8List data);
}
```

## Saved vocabulary
- Save is per WordSense and an upsert on its Stable_Identifier, so repeated saves leave one item. Saving one sense does not affect other senses of the same lexeme.
- Creating an item stores a headword and definition snapshot, used when the item later becomes orphaned.
- Collections can be created, renamed and deleted. Deleting a Collection keeps its items and removes only membership links.
- Tags and a note attach to an item.
- Removing an item removes its memberships, tags and note, and hard-deletes its flashcard (no archive).

## Flashcards and SRS
`SrsAlgorithm` is injected, not hard-coded. See [ADR 0004](adr/0004-sm2-behind-srsalgorithm.md).

```dart
abstract class SrsAlgorithm {
  SrsState initial();
  SrsState schedule(SrsState previous, ReviewRating rating, DateTime now);
}
```
`Sm2Algorithm` keeps `{repetitions, easeFactor, intervalDays}`:
- Rating below 3: `repetitions = 0`, `intervalDays = 1`.
- Rating 3 or higher: `repetitions += 1`. Interval is 1 after the first pass, 6 after the second, then `interval * easeFactor`. Ease factor changes by the standard SM-2 delta and is floored at 1.3.
- `nextReviewTime = now + intervalDays`.

`FsrsAlgorithm` (FSRS-6, PM-6) is the second implementation. See [ADR 0007](adr/0007-fsrs-alongside-sm2.md) and `.kiro/specs/pm-6-fsrs/`.
- State is stored in `SrsState.algorithmData` as `phase`, `step`, `stability`, `difficulty` and `lastReview`. `easeFactor` is 0.0 and unused.
- Ratings: `ReviewRating` 0 to 2 map to Again, 3 to Hard, 4 to Good and 5 to Easy (`fsrsGradeOf`). `reviewRatingOf` converts an FSRS button back.
- New and lapsed cards go through learning steps of 1 and 10 minutes (relearning 10 minutes). Then intervals come from Stability and the desired retention (default 0.9), between 1 day and `maximumIntervalDays` (default 36,500).
- There is no interval fuzz, so `schedule` stays pure.
- `SrsDispatcher(defaultAlgorithm: FsrsAlgorithm(), others: [Sm2Algorithm()])` schedules each card with the algorithm named by its discriminator, so SM-2 cards keep SM-2 after the switch.
- `rescheduleFromHistory(flashcardId, fsrs)` converts a card to FSRS by replaying its `REVIEW_HISTORY`. It writes nothing if the replay fails.
- SDK: `LexiconSdkBuilder.withSrsAlgorithm(SrsAlgorithmChoice.fsrs)`. The default is SM-2.

`schedule` is pure and deterministic, and next review time is always after `now`. A higher rating from the same state never yields an earlier review than a lower rating. Due cards are those with next review time not later than the supplied time. Starting a session records it as a distinct `started` state. Each review appends a `REVIEW_HISTORY` row.

## Backup
`exportBackup` returns a copy of the User_Database file. `restoreBackup` replaces it, going through the normal migration path.
