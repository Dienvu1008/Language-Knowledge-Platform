import 'package:drift/native.dart';
import 'package:glados/glados.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

class _Senses implements WordSenseRepository {
  _Senses(this.items);
  final Map<String, WordSense> items;
  @override
  Future<WordSense?> getById(StableId id) async => items[id.value];
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async =>
      items.values.where((s) => s.lexemeId == lexemeId).toList();
}

class _Lexemes implements LexemeRepository {
  _Lexemes(this.items);
  final Map<String, Lexeme> items;
  @override
  Future<Lexeme?> getById(StableId id) async => items[id.value];
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

void main() {
  final src = StableId('src');
  final en = LanguageCode('en');
  final lexeme = Lexeme(
      id: StableId('lex1'),
      lemma: 'bank',
      languageCode: en,
      partOfSpeech: 'noun',
      sourceRecordId: src);

  // Feature: language-knowledge-platform, Property 35: Collection deletion preserves saved items
  // **Validates: Requirements 12.6**
  Glados3(any.intInRange(0, 7), any.intInRange(1, 4), any.intInRange(0, 1 << 20),
          ExploreConfig(numRuns: 100))
      .test('deleting a collection keeps all saved items, removes memberships',
          (itemCount, collectionCount, bits) async {
    final senses = {
      for (var i = 0; i < itemCount; i++)
        's$i': WordSense(
            id: StableId('s$i'),
            lexemeId: lexeme.id,
            definitionText: 'def $i',
            definitionLanguageCode: en,
            senseOrder: i,
            sourceRecordId: src),
    };
    final db = UserDatabase(NativeDatabase.memory());
    try {
      var counter = 0;
      var tick = 0;
      final engine = DefaultLearningEngine(
        db: db,
        senses: _Senses(senses),
        lexemes: _Lexemes({'lex1': lexeme}),
        srsAlgorithm: const Sm2Algorithm(),
        idGenerator: () => 'id${counter++}',
        clock: () => DateTime.utc(2024, 1, 1).add(Duration(seconds: tick++)),
      );

      final items = <SavedVocabularyItem>[];
      for (var i = 0; i < itemCount; i++) {
        items.add((await engine.saveWordSense(StableId('s$i'))).valueOrNull!);
      }
      final collections = <Collection>[];
      for (var c = 0; c < collectionCount; c++) {
        collections.add(
            (await engine.createCollection('col $c')).valueOrNull!);
      }
      // Membership of item i in collection c decided by a bit of `bits`.
      bool member(int i, int c) => (bits >> (i * collectionCount + c)) & 1 == 1;
      for (var i = 0; i < itemCount; i++) {
        for (var c = 0; c < collectionCount; c++) {
          if (member(i, c)) {
            await engine.addToCollection(items[i].id, collections[c].id);
          }
        }
      }

      final target = collections.first;
      expect((await engine.deleteCollection(target.id)).isSuccess, isTrue);

      // Every saved item remains.
      final remaining = await engine.listSavedItems();
      expect(remaining.map((i) => i.id.value).toSet(),
          items.map((i) => i.id.value).toSet());
      // Deleted collection is gone; others remain.
      expect((await engine.listCollections()).map((c) => c.id.value).toSet(),
          collections.skip(1).map((c) => c.id.value).toSet());
      // Memberships to the deleted collection are gone; others untouched.
      for (var i = 0; i < itemCount; i++) {
        final ofItem = (await engine.getCollectionsOfItem(items[i].id))
            .valueOrNull!
            .map((c) => c.id.value)
            .toSet();
        final expected = {
          for (var c = 1; c < collectionCount; c++)
            if (member(i, c)) collections[c].id.value
        };
        expect(ofItem, expected);
      }
    } finally {
      await db.close();
    }
  });
}
