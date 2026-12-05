import 'package:drift/drift.dart' show driftRuntimeOptions;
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
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // Feature: language-knowledge-platform, Property 34: Independent sense-level saving
  // **Validates: Requirements 12.2**
  Glados2(any.intInRange(2, 8), any.intInRange(1, 256),
          ExploreConfig(numRuns: 100))
      .test(
          'saving a subset of a lexeme\'s senses saves exactly those senses',
          (senseCount, mask) async {
    final src = StableId('src');
    final en = LanguageCode('en');
    final lexeme = Lexeme(
        id: StableId('lex1'),
        lemma: 'bank',
        languageCode: en,
        partOfSpeech: 'noun',
        sourceRecordId: src);
    final senseMap = <String, WordSense>{
      for (var i = 0; i < senseCount; i++)
        's$i': WordSense(
            id: StableId('s$i'),
            lexemeId: lexeme.id,
            definitionText: 'definition $i',
            definitionLanguageCode: en,
            senseOrder: i,
            sourceRecordId: src),
    };
    final db = UserDatabase(NativeDatabase.memory());
    addTearDown(db.close);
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

    // Non-empty subset of senses to save; unsaved senses must stay unsaved.
    final chosen = <int>{
      for (var i = 0; i < senseCount; i++)
        if (mask & (1 << i) != 0) i,
    };
    if (chosen.isEmpty) chosen.add(0);

    final saved = <int, SavedVocabularyItem>{};
    for (final i in chosen) {
      final r = await engine.saveWordSense(StableId('s$i'));
      expect(r.isSuccess, isTrue);
      saved[i] = r.valueOrNull!;

      // After each save, only senses saved so far exist as items.
      final ids = (await engine.listSavedItems())
          .map((e) => e.wordSenseId.value)
          .toSet();
      expect(ids, saved.keys.map((k) => 's$k').toSet());
    }

    final items = await engine.listSavedItems();
    expect(items, hasLength(chosen.length));
    for (var i = 0; i < senseCount; i++) {
      final matches = items.where((e) => e.wordSenseId == StableId('s$i'));
      if (chosen.contains(i)) {
        expect(matches, hasLength(1));
        expect(matches.single.id, saved[i]!.id);
        expect(matches.single.definitionSnapshot, 'definition $i');
      } else {
        expect(matches, isEmpty);
      }
    }
  });
}
