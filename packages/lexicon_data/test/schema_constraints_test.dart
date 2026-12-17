import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

/// Schema-level checks for requirement rows that had no test:
/// 1.9 and 1.10 (every relation type and form kind is stored and read
/// back), 3.7 (no foreign key crosses the two databases).
void main() {
  late Directory tmp;
  setUpAll(() => tmp = Directory.systemTemp.createTempSync('lkp_schema_'));
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('1.9: every required relation type exists', () {
    expect(
        WordRelationType.values.map((t) => t.name),
        containsAll(const [
          'synonym', 'antonym', 'related', 'derivation', 'wordFamily',
          'hypernym', 'hyponym',
        ]));
  });

  test('1.10: every required form kind exists', () {
    expect(
        LexemeFormKind.values.map((k) => k.name),
        containsAll(const [
          'lemma', 'plural', 'inflection', 'comparative', 'superlative',
          'alternativeSpelling', 'regionalVariant',
        ]));
  });

  test('1.9, 1.10: every relation type and form kind round-trips through '
      'the Knowledge_Database', () async {
    final file = File('${tmp.path}/kinds.sqlite');
    await writeGermanSampleRelease(file);
    final raw = sqlite.sqlite3.open(file.path);
    try {
      for (final (i, k) in LexemeFormKind.values.indexed) {
        raw.execute('INSERT INTO lexeme_form VALUES (?, ?, ?, ?)',
            ['f_kind_$i', GermanSample.hausLexeme, 'form $i', k.name]);
      }
      for (final (i, t) in WordRelationType.values.indexed) {
        raw.execute('INSERT INTO word_relation VALUES (?, ?, ?, ?, ?)',
            ['r_kind_$i', GermanSample.hausLexeme, 'l_tuer', t.name, 'src']);
      }
    } finally {
      raw.dispose();
    }
    final repos = (await KnowledgeRepositories.openReadOnly(file)).valueOrNull!;
    try {
      final haus = StableId(GermanSample.hausLexeme);
      final forms = await repos.lexemes.getForms(haus);
      expect({for (final f in forms) f.kind}, LexemeFormKind.values.toSet());
      final relations = await repos.wordRelations.getFromLexeme(haus);
      expect({for (final r in relations) r.type}, WordRelationType.values.toSet());
      for (final t in WordRelationType.values) {
        expect(
            [for (final r in await repos.wordRelations.getFromLexeme(haus, type: t)) r.type],
            [t]);
      }
    } finally {
      await repos.close();
    }
  });

  test('3.7: no foreign key points into the other database', () async {
    final kFile = File('${tmp.path}/k.sqlite');
    await writeGermanSampleRelease(kFile);
    final uFile = File('${tmp.path}/u.sqlite');
    final udb = UserDatabase(NativeDatabase(uFile));
    await udb.customSelect('SELECT 1').get();
    await udb.close();

    Map<String, Set<String>> targets(String path) {
      final db = sqlite.sqlite3.open(path, mode: sqlite.OpenMode.readOnly);
      try {
        final tables = [
          for (final r in db.select("SELECT name FROM sqlite_master WHERE "
              "type = 'table' AND name NOT LIKE 'sqlite_%'"))
            r.columnAt(0) as String,
        ];
        return {
          for (final t in tables)
            t: {
              for (final fk in db.select('PRAGMA foreign_key_list("$t")'))
                fk['table'] as String,
            },
        };
      } finally {
        db.dispose();
      }
    }

    for (final (path, other) in [
      (kFile.path, uFile.path),
      (uFile.path, kFile.path),
    ]) {
      final own = targets(path);
      final otherTables = targets(other).keys.toSet();
      for (final e in own.entries) {
        for (final target in e.value) {
          expect(own.containsKey(target), isTrue,
              reason: '${e.key} -> $target must stay in its database');
          expect(otherTables.contains(target) && !own.containsKey(target),
              isFalse);
        }
      }
    }
  });
}
