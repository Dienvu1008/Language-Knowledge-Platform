import 'dart:io';

import 'package:lexicon_data/src/install/knowledge_database_installer.dart';
import 'package:lexicon_data/src/user/user_database.dart';
import 'package:lexicon_data/src/user/user_database_migrator.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late UserDatabase user;

  File makeRelease(String name, List<String> senseIds,
      {Map<String, String> remap = const {}}) {
    final f = File('${dir.path}/$name');
    final db = sqlite.sqlite3.open(f.path);
    db.execute('CREATE TABLE word_sense (stable_id TEXT PRIMARY KEY);'
        'CREATE TABLE id_remap (old_stable_id TEXT PRIMARY KEY, '
        'new_stable_id TEXT NOT NULL);');
    for (final s in senseIds) {
      db.execute('INSERT INTO word_sense VALUES (?)', [s]);
    }
    remap.forEach((o, n) =>
        db.execute('INSERT INTO id_remap VALUES (?, ?)', [o, n]));
    db.dispose();
    return f;
  }

  Future<void> save(String id, String sense) => user.customStatement(
      'INSERT INTO saved_vocabulary_items (id, word_sense_stable_id, '
      "headword_snapshot, definition_snapshot, created_at, last_modified) "
      "VALUES (?, ?, 'hw', 'def', 0, 0)",
      [id, sense]);

  Future<Map<String, (String, bool)>> items() async {
    final rows = await user
        .customSelect('SELECT id, word_sense_stable_id s, is_orphaned o, '
            'headword_snapshot h FROM saved_vocabulary_items')
        .get();
    return {
      for (final r in rows)
        r.read<String>('id'): (r.read<String>('s'), r.read<int>('o') != 0)
    };
  }

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('installer_test');
    user = (await UserDatabaseMigrator().open(File('${dir.path}/user.db')))
        .valueOrNull!;
    await save('a', 'keep');
    await save('b', 'old');
    await save('c', 'gone');
  });

  tearDown(() async {
    await user.close();
    dir.deleteSync(recursive: true);
  });

  test('installs, repoints via remap, orphans the rest', () async {
    final rel = makeRelease('r2.sqlite', ['keep', 'new'], remap: {'old': 'new'});
    final active = File('${dir.path}/knowledge.sqlite');
    final sum = await KnowledgeDatabaseInstaller.sha256Of(rel);
    final r = await KnowledgeDatabaseInstaller().install(
        candidate: rel,
        expectedSha256: sum,
        active: active,
        userDatabase: user);
    expect(r.isSuccess, isTrue);
    expect(r.valueOrNull!.resolution.repointed, 1);
    expect(active.existsSync(), isTrue);
    expect(File('${active.path}.tmp').existsSync(), isFalse);
    final m = await items();
    expect(m['a'], ('keep', false));
    expect(m['b'], ('new', false));
    expect(m['c'], ('gone', true));
  });

  test('checksum mismatch keeps previous release', () async {
    final active = makeRelease('knowledge.sqlite', ['x']);
    final before = active.readAsBytesSync();
    final rel = makeRelease('r2.sqlite', ['keep']);
    final r = await KnowledgeDatabaseInstaller().install(
        candidate: rel,
        expectedSha256: '0' * 64,
        active: active,
        userDatabase: user);
    expect(r.isFailure, isTrue);
    expect(active.readAsBytesSync(), before);
    expect(File('${active.path}.tmp').existsSync(), isFalse);
    expect((await items())['c'], ('gone', false));
  });

  test('malformed remap JSON degrades to orphaning', () async {
    final rel = makeRelease('r2.sqlite', ['keep', 'new']);
    final r = await KnowledgeDatabaseInstaller().install(
        candidate: rel,
        expectedSha256: await KnowledgeDatabaseInstaller.sha256Of(rel),
        active: File('${dir.path}/knowledge.sqlite'),
        userDatabase: user,
        remapJson: '{not json');
    expect(r.isSuccess, isTrue);
    expect(r.valueOrNull!.resolution.remapDegraded, isTrue);
    expect((await items())['b'], ('old', true));
  });
}
