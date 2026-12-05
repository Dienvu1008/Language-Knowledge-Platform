import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:glados/glados.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // Feature: language-knowledge-platform, Property 27: History recording respects the disabled flag
  // **Validates: Requirements 8.5**
  Glados2(any.listWithLengthInRange(0, 5, any.intInRange(0, 5)),
          any.listWithLengthInRange(0, 12, any.letterOrDigits),
          ExploreConfig(numRuns: 100))
      .test('no entries are created while recording is disabled',
          (priorPicks, queries) async {
    final db = UserDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var n = 0;
    final history = LookupHistoryService(
        db: db,
        clock: () => DateTime.utc(2024, 1, 1),
        idGenerator: () => 'id${n++}');

    HistoryLookupContext ctx(String q) => HistoryLookupContext(
        token: q,
        surroundingText: 'text $q',
        sourceLanguage: LanguageCode('en'),
        kind: 'example');

    // Entries recorded while enabled.
    for (final p in priorPicks) {
      await history.recordLookup(
          wordSenseId: StableId('s$p'), queryText: 'q$p', context: ctx('q$p'));
    }
    final before = (await history.getLookupHistory()).map((e) => e.id).toList();
    expect(before, hasLength(priorPicks.length));

    await history.setLookupHistoryEnabled(false);
    for (var i = 0; i < queries.length; i++) {
      final r = await history.recordLookup(
          wordSenseId: StableId('s${i % 3}'),
          queryText: queries[i],
          context: ctx(queries[i]));
      expect(r, isNull);
    }

    final after = (await history.getLookupHistory()).map((e) => e.id).toList();
    expect(after, before);
  });
}
