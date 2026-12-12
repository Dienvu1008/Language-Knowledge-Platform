// 100 runs of two file databases each; schema version 2 has four more
// tables, which took the run past the default 30 s on Windows.
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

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

final _src = StableId('src');
final _en = LanguageCode('en');
final _lexeme = Lexeme(
    id: StableId('lex1'),
    lemma: 'bank',
    languageCode: _en,
    partOfSpeech: 'noun',
    sourceRecordId: _src);

WordSense _sense(String id, int order) => WordSense(
    id: StableId(id),
    lexemeId: _lexeme.id,
    definitionText: 'definition $id',
    definitionLanguageCode: _en,
    senseOrder: order,
    sourceRecordId: _src);

const _senseIds = ['s1', 's2', 's3'];

DefaultLearningEngine _engineOf(UserDatabase db) => DefaultLearningEngine(
      db: db,
      senses: _Senses({
        for (var i = 0; i < _senseIds.length; i++)
          _senseIds[i]: _sense(_senseIds[i], i),
      }),
      lexemes: _Lexemes({'lex1': _lexeme}),
      srsAlgorithm: const Sm2Algorithm(),
    );

Future<List<Object?>> _snapshot(UserDatabase db) async => [
      for (final t in ['saved_vocabulary_items', 'collections', 'flashcards'])
        (await db.customSelect('SELECT * FROM $t ORDER BY 1').get())
            .map((r) => r.data)
            .toList(),
    ];

void main() {
  // Feature: language-knowledge-platform, Property 37: Backup export/restore round trip
  // Validates: Requirements 12.11
  //
  // Input: a bitmask choosing which senses to save (0..7), a bitmask choosing
  // which saved items get a flashcard, and a list of collection names.
  Glados3(any.intInRange(0, 8), any.intInRange(0, 8),
          any.list(any.letterOrDigits),
          ExploreConfig(numRuns: 100))
      .test('export then restore reproduces the same User_Database content',
          (saveMask, cardMask, names) async {
    final tmp = Directory.systemTemp.createTempSync('lkp_p37_');
    final opened = <UserDatabase>[];
    try {
      Future<UserDatabase> open(String name) async {
        final file = File('${tmp.path}${Platform.pathSeparator}$name');
        final db = (await UserDatabaseMigrator().open(file)).valueOrNull!;
        opened.add(db);
        return db;
      }

      final a = await open('a.db');
      final ea = _engineOf(a);
      for (var i = 0; i < _senseIds.length; i++) {
        if (saveMask & (1 << i) == 0) continue;
        final item = (await ea.saveWordSense(StableId(_senseIds[i]))).valueOrNull!;
        if (cardMask & (1 << i) != 0) await ea.enableFlashcard(item.id);
      }
      for (final n in names.take(4)) {
        if (n.trim().isNotEmpty) await ea.createCollection(n);
      }
      final before = await _snapshot(a);
      final backup = await ea.exportBackup();

      // Restore into a database holding different content.
      final b = await open('b.db');
      final eb = _engineOf(b);
      await eb.saveWordSense(StableId('s3'));
      await eb.createCollection('other');
      final result = await eb.restoreBackup(backup);

      expect(result.isSuccess, isTrue);
      expect(await _snapshot(b), before);
    } finally {
      for (final d in opened) {
        await d.close();
      }
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    }
  });
}
