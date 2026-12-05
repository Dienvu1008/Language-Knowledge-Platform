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

`schedule` is pure and deterministic, and next review time is always after `now`. A higher rating from the same state never yields an earlier review than a lower rating. Due cards are those with next review time not later than the supplied time. Starting a session records it as a distinct `started` state. Each review appends a `REVIEW_HISTORY` row.

## Backup
`exportBackup` returns a copy of the User_Database file. `restoreBackup` replaces it, going through the normal migration path.
