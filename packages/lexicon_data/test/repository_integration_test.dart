import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:test/test.dart';

/// Repository integration tests on real SQLite and the Dataset_Release
/// replacement test (Requirements 18.2, 18.8).
void main() {
  late Directory dir;
  late UserDatabase user;

  /// Builds a full-schema release file with one lexeme per sense id.
  Future<File> makeRelease(
    String name,
    String version,
    Map<String, String> senses, // senseId -> definition
    {Map<String, String> remap = const {}}) async {
    final f = File('${dir.path}/$name');
    final db = KnowledgeDatabase(NativeDatabase(f));
    for (final s in [
      "INSERT INTO language VALUES ('en','English')",
      "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin, update_history) VALUES ('src1','Wikt','CC-BY-SA','attr','en',1700000000,'$version','unverified','imported','[]')",
      "INSERT INTO lexeme VALUES ('lex1','run','run','en','verb','src1')",
      "INSERT INTO dataset_release VALUES ('$version','x',1700000000)",
    ]) {
      await db.customStatement(s);
    }
    var order = 0;
    for (final e in senses.entries) {
      await db.customStatement(
          'INSERT INTO word_sense VALUES (?, ?, ?, ?, ?, ?)',
          [e.key, 'lex1', e.value, 'en', order++, 'src1']);
    }
    for (final e in remap.entries) {
      await db.customStatement('INSERT INTO id_remap VALUES (?, ?, ?)',
          [e.key, e.value, version]);
    }
    await db.close();
    return f;
  }

  Future<void> exec(String sql, [List<Object?> args = const []]) =>
      user.customStatement(sql, args);

  Future<void> seedUser() async {
    for (final id in ['a', 'b', 'c']) {
      await exec(
          'INSERT INTO saved_vocabulary_items (id, word_sense_stable_id, '
          'headword_snapshot, definition_snapshot, created_at, last_modified) '
          "VALUES (?, ?, 'hw_' || ?, 'def_' || ?, 0, 0)",
          [id, 's_$id', id, id]);
    }
    await exec("INSERT INTO collections VALUES ('col1','Fav',0,0)");
    await exec("INSERT INTO collection_memberships VALUES ('m1','a','col1',0)");
    await exec("INSERT INTO tags VALUES ('t1','c','verbs',0)");
    await exec("INSERT INTO notes VALUES ('n1','b','my note',0)");
    await exec("INSERT INTO flashcards VALUES ('f1','a','front','back','{}',0,0)");
    await exec("INSERT INTO review_history VALUES ('h1','f1',3,0,0,1,0)");
    await exec("INSERT INTO lookup_history_entries VALUES "
        "('l1','s_a','run','{}',0,0)");
    await exec("INSERT INTO user_preferences VALUES ('p1','theme','\"dark\"',0)");
  }

  const userTables = [
    'saved_vocabulary_items',
    'collections',
    'collection_memberships',
    'tags',
    'notes',
    'flashcards',
    'review_history',
    'lookup_history_entries',
    'user_preferences',
  ];

  Future<Map<String, List<Object?>>> snapshotUser() async {
    final out = <String, List<Object?>>{};
    for (final t in userTables) {
      // Snapshot columns are compared; orphan flag and sense id are checked
      // separately because releases legitimately change them.
      final rows = await user.customSelect('SELECT * FROM $t ORDER BY id').get();
      out[t] = [
        for (final r in rows)
          {...r.data}
            ..remove('is_orphaned')
            ..remove('word_sense_stable_id')
            // Resolver touches last_modified on re-pointed/orphaned items.
            ..remove(t == 'saved_vocabulary_items' ? 'last_modified' : '')
      ];
    }
    return out;
  }

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('repo_integration');
    user = UserDatabase(NativeDatabase.memory());
    await seedUser();
  });

  tearDown(() async {
    await user.close();
    dir.deleteSync(recursive: true);
  });

  test('repositories read a release file installed on disk', () async {
    final rel = await makeRelease('r1.sqlite', '1.0', {'s1': 'to jog'});
    final active = File('${dir.path}/knowledge.sqlite');
    final install = await KnowledgeDatabaseInstaller().install(
        candidate: rel,
        expectedSha256: await KnowledgeDatabaseInstaller.sha256Of(rel),
        active: active,
        userDatabase: user);
    expect(install.isSuccess, isTrue);

    final repos = (await KnowledgeRepositories.openReadOnly(active)).valueOrNull!;
    addTearDown(repos.close);
    final senses = await repos.wordSenses.getByLexeme(StableId('lex1'));
    expect(senses.map((s) => s.id.value), ['s1']);
  });

  test('replacing the release with a newer one keeps all user records',
      () async {
    final active = File('${dir.path}/knowledge.sqlite');
    final installer = KnowledgeDatabaseInstaller();

    final r1 = await makeRelease('r1.sqlite', '1.0',
        {'s_a': 'one', 's_b': 'two', 's_c': 'three'});
    expect(
        (await installer.install(
                candidate: r1,
                expectedSha256: await KnowledgeDatabaseInstaller.sha256Of(r1),
                active: active,
                userDatabase: user))
            .isSuccess,
        isTrue);

    final before = await snapshotUser();

    // Release 2: s_a kept, s_b renamed to s_b2, s_c removed, s_new added.
    final r2 = await makeRelease(
        'r2.sqlite',
        '2.0',
        {'s_a': 'one v2', 's_b2': 'two v2', 's_new': 'new'},
        remap: {'s_b': 's_b2'});
    final result = await installer.install(
        candidate: r2,
        expectedSha256: await KnowledgeDatabaseInstaller.sha256Of(r2),
        active: active,
        userDatabase: user);
    expect(result.isSuccess, isTrue);

    // Repositories now serve the newer release.
    final repos = (await KnowledgeRepositories.openReadOnly(active)).valueOrNull!;
    addTearDown(repos.close);
    final senses = await repos.wordSenses.getByLexeme(StableId('lex1'));
    expect(senses.map((s) => s.id.value), ['s_a', 's_b2', 's_new']);

    // Every User_Database record is still present and unchanged.
    expect(await snapshotUser(), before);

    // Only references changed: kept, re-pointed, orphaned.
    final rows = await user
        .customSelect('SELECT id, word_sense_stable_id s, is_orphaned o '
            'FROM saved_vocabulary_items')
        .get();
    final m = {
      for (final r in rows) r.read<String>('id'): (r.read<String>('s'), r.read<int>('o') != 0)
    };
    expect(m['a'], ('s_a', false));
    expect(m['b'], ('s_b2', false));
    expect(m['c'], ('s_c', true));
  });
}
