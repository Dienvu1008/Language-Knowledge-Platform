import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:glados/glados.dart';
import 'package:lexicon_data/src/user/user_database.dart';
import 'package:lexicon_data/src/user/user_database_migrator.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'generated_migrations/schema.dart';

const _tables = [
  'saved_vocabulary_items',
  'collections',
  'collection_memberships',
  'tags',
  'notes',
  'flashcards',
  'lookup_history_entries',
  'user_preferences',
];

List<List<Object?>> _dump(sqlite.Database db, String table) => [
      for (final r in db.select('SELECT * FROM "$table" ORDER BY id'))
        r.values,
    ];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final verifier = SchemaVerifier(GeneratedHelper());

  // Feature: user-dictionary, Property UD5: Migration keeps every row
  // **Validates: Requirements 6.2**
  Glados(any.list(any.intInRange(0, 1000)), ExploreConfig(numRuns: 100)).test(
      'a random version 1 database migrates to version 2 unchanged',
      (raw) async {
    final schema = await verifier.schemaAt(1);
    final db = schema.rawDatabase;
    const t = 1700000000;
    for (final (i, r) in raw.take(40).indexed) {
      final item = 's$i';
      db.execute('INSERT INTO saved_vocabulary_items VALUES (?, ?, ?, ?, ?, ?, ?)',
          [item, 'ws-$i', 'h$r', 'd$r', r % 2, t + r, t + r]);
      if (r % 3 == 0) {
        db.execute('INSERT OR IGNORE INTO collections VALUES (?, ?, ?, ?)',
            ['c${r % 5}', 'C${r % 5}', t, t]);
        db.execute('INSERT INTO collection_memberships VALUES (?, ?, ?, ?)',
            ['m$i', item, 'c${r % 5}', t]);
      }
      if (r % 4 == 0) {
        db.execute('INSERT INTO tags VALUES (?, ?, ?, ?)', ['t$i', item, 'tag$r', t]);
      }
      if (r % 5 == 0) {
        db.execute('INSERT INTO notes VALUES (?, ?, ?, ?)', ['n$i', item, 'note $r', t]);
      }
      if (r % 7 == 0) {
        db.execute('INSERT INTO flashcards VALUES (?, ?, ?, ?, ?, ?, ?)',
            ['f$i', item, 'h$r', 'd$r', '{"algorithm":"sm2"}', t, t]);
      }
      db.execute('INSERT INTO lookup_history_entries VALUES (?, ?, ?, ?, ?, ?)',
          ['l$i', 'ws-$i', 'q$r', '{}', t, t]);
      if (r % 11 == 0) {
        db.execute('INSERT OR IGNORE INTO user_preferences VALUES (?, ?, ?, ?)',
            ['p${r % 3}', 'key${r % 3}', '"$r"', t]);
      }
    }
    final before = {for (final table in _tables) table: _dump(db, table)};

    final udb = UserDatabase(schema.newConnection(),
        migrator: UserDatabaseMigrator(steps: userMigrationSteps));
    try {
      await verifier.migrateAndValidate(udb, UserDatabase.currentSchemaVersion);
      for (final table in _tables) {
        final after = [
          for (final r in await udb
              .customSelect('SELECT * FROM "$table" ORDER BY id')
              .get())
            r.data.values.toList(),
        ];
        expect(after, before[table], reason: table);
      }
      for (final table in [
        'user_entry',
        'user_sense',
        'user_translation',
        'user_example',
      ]) {
        final n = await udb
            .customSelect('SELECT count(*) AS c FROM $table')
            .getSingle();
        expect(n.read<int>('c'), 0, reason: table);
      }
    } finally {
      await udb.close();
    }
  });
}
