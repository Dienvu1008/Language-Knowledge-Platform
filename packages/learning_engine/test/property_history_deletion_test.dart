import 'package:drift/native.dart';
import 'package:glados/glados.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

Future<(UserDatabase, LookupHistoryService, List<LookupHistoryEntry>)> _seed(
    int count) async {
  final db = UserDatabase(NativeDatabase.memory());
  var counter = 0;
  var now = DateTime.utc(2024, 1, 1);
  final history = LookupHistoryService(
      db: db, clock: () => now, idGenerator: () => 'id${counter++}');
  final entries = <LookupHistoryEntry>[];
  for (var i = 0; i < count; i++) {
    now = now.add(Duration(seconds: i % 3));
    final e = await history.recordLookup(
        wordSenseId: StableId('s${i % 4}'),
        queryText: 'word$i',
        context: HistoryLookupContext(
            token: 'word$i',
            surroundingText: 'text word$i here',
            sourceLanguage: LanguageCode('en'),
            kind: 'definition'));
    entries.add(e!);
  }
  return (db, history, entries);
}

void main() {
  // Feature: language-knowledge-platform, Property 28: History deletion removes exactly the targeted entries
  // **Validates: Requirements 8.3, 8.4**
  Glados2(any.intInRange(1, 15), any.intInRange(0, 1000),
          ExploreConfig(numRuns: 100))
      .test('deleting one entry removes exactly that entry', (count, pick) async {
    final (db, history, entries) = await _seed(count);
    try {
      final target = entries[pick % count];
      final before = (await history.getLookupHistory()).map((e) => e.id).toList();
      final r = await history.deleteLookupHistoryEntry(target.id);
      expect(r.isSuccess, isTrue);
      final after = (await history.getLookupHistory()).map((e) => e.id).toList();
      expect(after, before.where((id) => id != target.id).toList(),
          reason: 'all other entries remain, in the same order');
      expect(after, isNot(contains(target.id)));
    } finally {
      await db.close();
    }
  });

  // Feature: language-knowledge-platform, Property 28: History deletion removes exactly the targeted entries
  // **Validates: Requirements 8.3, 8.4**
  Glados(any.intInRange(0, 15), ExploreConfig(numRuns: 100))
      .test('clearing history removes all entries', (count) async {
    final (db, history, entries) = await _seed(count);
    try {
      expect(await history.getLookupHistory(), hasLength(entries.length));
      await history.clearLookupHistory();
      expect(await history.getLookupHistory(), isEmpty);
    } finally {
      await db.close();
    }
  });
}
