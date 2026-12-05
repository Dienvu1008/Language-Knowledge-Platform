import 'package:drift/native.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:test/test.dart';

void main() {
  late UserDatabase db;
  late LookupHistoryService history;
  var counter = 0;
  var now = DateTime.utc(2024, 1, 1);

  HistoryLookupContext ctx(String token) => HistoryLookupContext(
      token: token,
      surroundingText: 'a sentence with $token in it',
      sourceLanguage: LanguageCode('en'),
      kind: 'example');

  Future<LookupHistoryEntry?> record(String q, {String sense = 's1'}) =>
      history.recordLookup(
          wordSenseId: StableId(sense), queryText: q, context: ctx(q));

  setUp(() {
    counter = 0;
    now = DateTime.utc(2024, 1, 1);
    db = UserDatabase(NativeDatabase.memory());
    history = LookupHistoryService(
        db: db, clock: () => now, idGenerator: () => 'id${counter++}');
  });

  tearDown(() => db.close());

  test('records entry with identifier, query, context and timestamp', () async {
    final e = await record('bank', sense: 'sense-42');
    expect(e, isNotNull);
    final all = await history.getLookupHistory();
    expect(all, hasLength(1));
    expect(all.single.wordSenseId, StableId('sense-42'));
    expect(all.single.queryText, 'bank');
    expect(all.single.context, ctx('bank'));
    expect(all.single.lookedUpAt.isAtSameMomentAs(now), isTrue);
  });

  test('returns newest first, including equal timestamps', () async {
    await record('a');
    now = now.add(const Duration(minutes: 1));
    await record('b');
    await record('c'); // same timestamp as b, inserted later
    final q = (await history.getLookupHistory()).map((e) => e.queryText);
    expect(q, ['c', 'b', 'a']);
  });

  test('deletes exactly one entry; unknown id is NotFound', () async {
    final a = (await record('a'))!;
    await record('b');
    expect((await history.deleteLookupHistoryEntry(a.id)).isSuccess, isTrue);
    expect((await history.getLookupHistory()).map((e) => e.queryText), ['b']);
    final again = await history.deleteLookupHistoryEntry(a.id);
    expect(again.isSuccess, isFalse);
  });

  test('clear removes all entries', () async {
    await record('a');
    await record('b');
    await history.clearLookupHistory();
    expect(await history.getLookupHistory(), isEmpty);
  });

  test('disabled preference stops recording; re-enable resumes', () async {
    expect(await history.isLookupHistoryEnabled(), isTrue);
    await record('kept');
    await history.setLookupHistoryEnabled(false);
    expect(await history.isLookupHistoryEnabled(), isFalse);
    expect(await record('skipped'), isNull);
    expect((await history.getLookupHistory()).map((e) => e.queryText),
        ['kept']);
    await history.setLookupHistoryEnabled(true);
    await record('again');
    expect(await history.getLookupHistory(), hasLength(2));
    final prefs = await db.select(db.userPreferences).get();
    expect(prefs, hasLength(1));
    expect(prefs.single.key, LookupHistoryService.recordingPreferenceKey);
  });
}
