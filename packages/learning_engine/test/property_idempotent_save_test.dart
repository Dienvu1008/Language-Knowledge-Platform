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
  final senseMap = {
    for (var i = 0; i < 4; i++)
      's$i': WordSense(
          id: StableId('s$i'),
          lexemeId: lexeme.id,
          definitionText: 'definition $i',
          definitionLanguageCode: en,
          senseOrder: i,
          sourceRecordId: src),
  };

  // Feature: language-knowledge-platform, Property 33: Saving a WordSense is idempotent on identity
  // **Validates: Requirements 12.3**
  Glados(any.listWithLengthInRange(1, 12, any.intInRange(0, 4)),
          ExploreConfig(numRuns: 100))
      .test('repeated saves yield exactly one item per WordSense', (picks) async {
    final db = UserDatabase(NativeDatabase.memory());
    try {
      var counter = 0;
      var tick = 0;
      final engine = DefaultLearningEngine(
        db: db,
        senses: _Senses(senseMap),
        lexemes: _Lexemes({'lex1': lexeme}),
        srsAlgorithm: const Sm2Algorithm(),
        idGenerator: () => 'id${counter++}',
        clock: () => DateTime.utc(2024, 1, 1).add(Duration(seconds: tick++)),
      );

      final firstIds = <String, StableId>{};
      for (final p in picks) {
        final item = (await engine.saveWordSense(StableId('s$p'))).valueOrNull!;
        final first = firstIds.putIfAbsent('s$p', () => item.id);
        expect(item.id, first, reason: 'identity must be stable for s$p');
      }

      final saved = await engine.listSavedItems();
      expect(saved, hasLength(firstIds.length));
      expect(saved.map((i) => i.wordSenseId.value).toSet(), firstIds.keys.toSet());
    } finally {
      await db.close();
    }
  });
}
