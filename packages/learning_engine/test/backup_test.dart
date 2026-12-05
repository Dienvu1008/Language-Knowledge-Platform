import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:test/test.dart';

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
  late Directory tmp;
  final opened = <UserDatabase>[];
  final src = StableId('src');
  final en = LanguageCode('en');
  final lexeme = Lexeme(
      id: StableId('lex1'),
      lemma: 'bank',
      languageCode: en,
      partOfSpeech: 'noun',
      sourceRecordId: src);
  WordSense sense(String id, String def, int order) => WordSense(
      id: StableId(id),
      lexemeId: lexeme.id,
      definitionText: def,
      definitionLanguageCode: en,
      senseOrder: order,
      sourceRecordId: src);

  setUp(() => tmp = Directory.systemTemp.createTempSync('lkp_backup_test_'));

  tearDown(() async {
    for (final d in opened) {
      await d.close();
    }
    opened.clear();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<UserDatabase> openDb(String name, {UserDatabaseMigrator? migrator}) async {
    final file = File('${tmp.path}${Platform.pathSeparator}$name');
    final result = await (migrator ?? UserDatabaseMigrator()).open(file);
    final db = result.valueOrNull!;
    opened.add(db);
    return db;
  }

  DefaultLearningEngine engineOf(UserDatabase db) => DefaultLearningEngine(
        db: db,
        senses: _Senses({
          's1': sense('s1', 'financial institution', 0),
          's2': sense('s2', 'river side', 1),
        }),
        lexemes: _Lexemes({'lex1': lexeme}),
        srsAlgorithm: const Sm2Algorithm(),
      );

  Future<List<Object?>> snapshot(UserDatabase db) async => [
        for (final t in [
          'saved_vocabulary_items',
          'collections',
          'flashcards',
        ])
          (await db.customSelect('SELECT * FROM $t ORDER BY 1').get())
              .map((r) => r.data)
              .toList(),
      ];

  test('export then restore into another file database round-trips content',
      () async {
    final a = await openDb('a.db');
    final ea = engineOf(a);
    final item = (await ea.saveWordSense(StableId('s1'))).valueOrNull!;
    await ea.enableFlashcard(item.id);
    await ea.createCollection('Travel');
    final backup = await ea.exportBackup();

    final b = await openDb('b.db');
    final eb = engineOf(b);
    await eb.saveWordSense(StableId('s2'));
    final result = await eb.restoreBackup(backup);

    expect(result.isSuccess, isTrue);
    expect(await snapshot(b), await snapshot(a));
    expect((await eb.listSavedItems()).single.id, item.id);
  });

  test('restore of an older backup migrates it', () async {
    final old = await openDb('old.db');
    await engineOf(old).saveWordSense(StableId('s1'));
    final backup = await engineOf(old).exportBackup();

    final newer = await openDb('new.db',
        migrator: UserDatabaseMigrator(
          targetVersion: 2,
          steps: [
            UserMigrationStep(from: 1, to: 2, run: (m) async {}),
          ],
        ));
    final result = await engineOf(newer).restoreBackup(backup);

    expect(result.isSuccess, isTrue);
    expect(await engineOf(newer).listSavedItems(), hasLength(1));
  });

  test('newer-than-supported backup is rejected and current data kept',
      () async {
    final future = await openDb('future.db');
    await future.customStatement('PRAGMA user_version = 99');
    final backup = await engineOf(future).exportBackup();

    final cur = await openDb('cur.db');
    final e = engineOf(cur);
    await e.saveWordSense(StableId('s2'));
    final before = await snapshot(cur);
    final result = await e.restoreBackup(backup);

    expect(result.errorOrNull, isA<MigrationFailedError>());
    expect(await snapshot(cur), before);
  });

  test('corrupt or empty backup is rejected and current data kept', () async {
    final cur = await openDb('cur.db');
    final e = engineOf(cur);
    await e.saveWordSense(StableId('s1'));
    final before = await snapshot(cur);

    final good = await e.exportBackup();
    final truncatedHeader = Uint8List.fromList(good.sublist(0, 50));
    final garbage = Uint8List.fromList(List.filled(4096, 7));

    for (final bad in [Uint8List(0), garbage, truncatedHeader]) {
      final result = await e.restoreBackup(bad);
      expect(result.errorOrNull, isA<MigrationFailedError>());
      expect(await snapshot(cur), before);
    }
  });

  test('exports from an in-memory database too', () async {
    final db = UserDatabase(NativeDatabase.memory());
    opened.add(db);
    final bytes = await engineOf(db).exportBackup();
    expect(bytes, isNotEmpty);
  });
}
