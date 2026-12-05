import 'package:drift/native.dart';
import 'package:glados/glados.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

void main() {
  // Feature: language-knowledge-platform, Property 26: Lookup history append and ordering
  // **Validates: Requirements 8.1, 8.2**
  // Each pick encodes (sense index, time delta in seconds, 0..2). Timestamps
  // never decrease, so the expected order is exactly reverse insertion order,
  // which also covers equal timestamps (delta 0).
  Glados(any.listWithLengthInRange(0, 15, any.intInRange(0, 4 * 3)),
          ExploreConfig(numRuns: 100))
      .test('each lookup appends one entry; history is newest first',
          (picks) async {
    final db = UserDatabase(NativeDatabase.memory());
    try {
      var counter = 0;
      var now = DateTime.utc(2024, 1, 1);
      final history = LookupHistoryService(
          db: db, clock: () => now, idGenerator: () => 'id${counter++}');

      final expected = <(String sense, String query, DateTime at, StableId id)>[];
      for (var i = 0; i < picks.length; i++) {
        final sense = 's${picks[i] % 4}';
        final delta = picks[i] ~/ 4;
        now = now.add(Duration(seconds: delta));
        final query = 'word$i';
        final entry = await history.recordLookup(
            wordSenseId: StableId(sense),
            queryText: query,
            context: HistoryLookupContext(
                token: query,
                surroundingText: 'text $query here',
                sourceLanguage: LanguageCode('en'),
                kind: 'definition'));
        expect(entry, isNotNull);
        expected.add((sense, query, now, entry!.id));

        final all = await history.getLookupHistory();
        expect(all, hasLength(expected.length), reason: 'one entry appended');
      }

      final all = await history.getLookupHistory();
      final reversed = expected.reversed.toList();
      expect(all.map((e) => e.id), reversed.map((e) => e.$4));
      for (var i = 0; i < all.length; i++) {
        expect(all[i].wordSenseId, StableId(reversed[i].$1));
        expect(all[i].queryText, reversed[i].$2);
        expect(all[i].lookedUpAt.isAtSameMomentAs(reversed[i].$3), isTrue);
      }
      for (var i = 1; i < all.length; i++) {
        expect(all[i - 1].lookedUpAt.isBefore(all[i].lookedUpAt), isFalse,
            reason: 'timestamps must not increase down the list');
      }
    } finally {
      await db.close();
    }
  });
}
