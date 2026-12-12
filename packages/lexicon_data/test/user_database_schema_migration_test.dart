// Migration tests from each prior User_Database schema snapshot
// (Requirements 18.7, 3.4).
//
// Snapshots live in `drift_schemas/user/drift_schema_vN.json`. When the schema
// changes, add the next snapshot and regenerate the helpers:
//
//   dart run drift_dev schema dump lib/src/user/user_database.dart \
//       drift_schemas/user/drift_schema_vN.json
//   dart run drift_dev schema generate drift_schemas/user \
//       test/generated_migrations/
//
// Then add a seed for version N to [_seeds] and the matching
// UserMigrationStep(s) to [_steps]. Every prior version is tested
// automatically.
import 'package:drift_dev/api/migrations_native.dart';
import 'package:lexicon_data/src/user/user_database.dart';
import 'package:lexicon_data/src/user/user_database_migrator.dart'
    show UserMigrationStep, UserDatabaseMigrator, userMigrationSteps;
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

import 'generated_migrations/schema.dart';

/// Migration steps from each prior version up to
/// [UserDatabase.currentSchemaVersion]: the ones the platform ships.
final List<UserMigrationStep> _steps = userMigrationSteps;

/// Tables added by version 2 (user dictionary), empty after an upgrade.
const Map<String, int> _v2NewTables = {
  'user_entry': 0,
  'user_sense': 0,
  'user_translation': 0,
  'user_example': 0,
};

/// Tables whose rows must survive every upgrade, keyed by table name, with the
/// seeded row count.
const Map<String, int> _v1Rows = {
  'saved_vocabulary_items': 2,
  'collections': 1,
  'collection_memberships': 1,
  'tags': 1,
  'notes': 1,
  'flashcards': 1,
  'review_history': 1,
  'review_sessions': 1,
  'lookup_history_entries': 1,
  'consent_grants': 1,
  'user_preferences': 1,
  'skill_progress': 1,
};

/// Seeds the database at schema version [version] and returns the expected
/// row count per table.
final Map<int, Map<String, int> Function(sqlite.Database)> _seeds = {
  1: (db) => {..._seedV1(db), ..._v2NewTables},
  2: _seedV2,
};

Map<String, int> _seedV2(sqlite.Database db) {
  final v1 = _seedV1(db);
  const t = 1700000000;
  db.execute('''
    INSERT INTO user_entry VALUES
      ('u-e1', 'skibidi', 'skibidi', 'en', 'adj', $t, $t);
    INSERT INTO user_sense VALUES
      ('u-s1', 'u-e1', NULL, NULL, 'silly', 'en', 0, $t, $t),
      ('u-s2', 'lexeme-house', 'house', 'en', 'my home', 'en', 0, $t, $t);
    INSERT INTO user_translation VALUES
      ('u-t1', 'u-s1', 'ngớ ngẩn', 'ngo ngan', 'vi', $t, $t);
    INSERT INTO user_example VALUES
      ('u-x1', 'u-s1', 'That is so skibidi.', 'en', $t, $t);
  ''');
  return {
    ...v1,
    'user_entry': 1,
    'user_sense': 2,
    'user_translation': 1,
    'user_example': 1,
  };
}

Map<String, int> _seedV1(sqlite.Database db) {
  const t = 1700000000;
  db.execute('''
    INSERT INTO saved_vocabulary_items VALUES
      ('s1', 'ws-1', 'run', 'to move fast', 0, $t, $t),
      ('s2', 'ws-2', 'walk', 'to move slowly', 1, $t, $t);
    INSERT INTO collections VALUES ('c1', 'Verbs', $t, $t);
    INSERT INTO collection_memberships VALUES ('m1', 's1', 'c1', $t);
    INSERT INTO tags VALUES ('t1', 's1', 'motion', $t);
    INSERT INTO notes VALUES ('n1', 's1', 'remember this', $t);
    INSERT INTO flashcards VALUES
      ('f1', 's1', 'run', 'to move fast', '{"algorithm":"sm2"}', $t, $t);
    INSERT INTO review_history VALUES ('r1', 'f1', 3, $t, $t, $t, $t);
    INSERT INTO review_sessions VALUES ('rs1', $t, NULL, 'started', $t);
    INSERT INTO lookup_history_entries VALUES ('l1', 'ws-1', 'run', '{}', $t, $t);
    INSERT INTO consent_grants VALUES ('g1', 'provider', 1, $t, $t);
    INSERT INTO user_preferences VALUES ('p1', 'theme', '"dark"', $t);
    INSERT INTO skill_progress VALUES ('sp1', 'reading', 'B1', '{}', $t);
  ''');
  return _v1Rows;
}

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('schema snapshots', () {
    test('a snapshot exists for every version up to the current one', () {
      expect(GeneratedHelper.versions,
          List.generate(UserDatabase.currentSchemaVersion, (i) => i + 1));
    });

    test('the live schema matches the latest snapshot', () async {
      final schema = await verifier.schemaAt(UserDatabase.currentSchemaVersion);
      final db = UserDatabase(schema.newConnection(),
          migrator: UserDatabaseMigrator(steps: _steps));
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, UserDatabase.currentSchemaVersion);
    });
  });

  group('upgrade to the current version keeps all rows', () {
    for (final from in GeneratedHelper.versions) {
      test('from schema v$from', () async {
        final seed = _seeds[from];
        expect(seed, isNotNull, reason: 'add a seed for schema v$from');

        final schema = await verifier.schemaAt(from);
        final expected = seed!(schema.rawDatabase);

        final db = UserDatabase(schema.newConnection(),
            migrator: UserDatabaseMigrator(steps: _steps));
        addTearDown(db.close);
        await verifier.migrateAndValidate(
            db, UserDatabase.currentSchemaVersion);

        // Rows must survive. Tables added or renamed by later versions need
        // their own expectations in the seed's map.
        for (final entry in expected.entries) {
          final rows = await db
              .customSelect('SELECT COUNT(*) AS c FROM "${entry.key}"')
              .getSingle();
          expect(rows.read<int>('c'), entry.value,
              reason: 'table ${entry.key} lost rows migrating from v$from');
        }
      });
    }
  });
}
