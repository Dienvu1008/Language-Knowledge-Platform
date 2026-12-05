// Post-MVP reservations in the schemas (Requirements 15.1, 15.2, 15.3, 15.6,
// 20.6, 20.7): reserved link tables, optional skill progress, sync-ready
// columns on every writable User_Database table.
import 'package:drift/drift.dart' show GeneratedDatabase;
import 'package:drift/native.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:test/test.dart';

Future<Set<String>> _tables(GeneratedDatabase db) async {
  final rows = await db
      .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
      .get();
  return {for (final r in rows) r.read<String>('name')};
}

void main() {
  group('Knowledge_Database reservations', () {
    late KnowledgeDatabase db;

    setUp(() async {
      db = KnowledgeDatabase.inMemory();
      await db.customStatement("INSERT INTO language VALUES ('fr','French')");
      await db.customStatement(
          "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) "
          "VALUES ('src','s','CC0-1.0','a','fr',1,'1','unverified','imported')");
      await db.customStatement(
          "INSERT INTO lexeme VALUES ('lex-chat','chat','chat','fr','noun','src')");
      await db.customStatement(
          "INSERT INTO word_sense VALUES ('sense-chat','lex-chat','a cat','fr',0,'src')");
    });
    tearDown(() => db.close());

    test('GRAMMAR_LINK exists and accepts rows with no grammar curriculum',
        () async {
      final tables = await _tables(db);
      expect(tables, contains('grammar_link'));
      // No grammar curriculum tables exist; only the reserved link table.
      expect(tables.where((t) => t.contains('grammar')), {'grammar_link'});

      await db.customStatement(
          "INSERT INTO grammar_link VALUES ('sense-chat','grammar:interested-in+noun')");
      await db.customStatement(
          "INSERT INTO grammar_link VALUES ('sense-chat','grammar:any-future-id')");
      final rows = await db.customSelect('SELECT * FROM grammar_link').get();
      expect(rows, hasLength(2));
    });

    test('MEDIA_LINK and MEDIA_ASSET exist and accept rows (15.2, 15.3)',
        () async {
      final tables = await _tables(db);
      expect(tables, containsAll(['media_link', 'media_asset']));

      await db.customStatement(
          "INSERT INTO media_asset VALUES ('m1','image','CC-BY-4.0','Photo by X','https://example.org/cat.jpg')");
      // A lexeme, a word sense, and an id with no row at all (a future grammar
      // topic) can all be linked, because entity_stable_id has no FK.
      for (final entity in ['lex-chat', 'sense-chat', 'grammar:topic-1']) {
        await db.customStatement(
            "INSERT INTO media_link VALUES ('$entity','m1')");
      }
      final rows = await db.customSelect('SELECT * FROM media_link').get();
      expect(rows, hasLength(3));
    });
  });

  group('User_Database reservations', () {
    late UserDatabase db;

    setUp(() async {
      db = UserDatabase(NativeDatabase.memory());
      await db.customSelect('SELECT 1').get();
    });
    tearDown(() => db.close());

    test('skill progress stores rows with and without a CEFR_Level (15.6)',
        () async {
      expect(await _tables(db), contains('skill_progress'));
      await db.customStatement(
          "INSERT INTO skill_progress VALUES ('p1','reading',NULL,'{}',1)");
      await db.customStatement(
          "INSERT INTO skill_progress VALUES ('p2','listening','B1','{\"done\":3}',1)");
      final rows = await db
          .customSelect('SELECT skill, cefr_level FROM skill_progress ORDER BY id')
          .get();
      expect(rows[0].read<String?>('cefr_level'), isNull);
      expect(rows[1].read<String?>('cefr_level'), 'B1');
    });

    test('every writable table has id and last_modified (20.6, 20.7)',
        () async {
      final tables = (await _tables(db))
          .where((t) => !t.startsWith('sqlite_'))
          .toList();
      expect(tables, isNotEmpty);
      expect(
          tables,
          containsAll([
            'saved_vocabulary_items',
            'collections',
            'collection_memberships',
            'tags',
            'notes',
            'flashcards',
            'review_history',
            'review_sessions',
            'lookup_history_entries',
            'consent_grants',
            'user_preferences',
            'skill_progress',
          ]));
      for (final t in tables) {
        final cols = {
          for (final r in await db.customSelect('PRAGMA table_info("$t")').get())
            r.read<String>('name'): r
        };
        expect(cols.keys, containsAll(['id', 'last_modified']), reason: t);
        expect(cols['id']!.read<int>('pk'), 1, reason: '$t.id is the key');
        expect(cols['last_modified']!.read<int>('notnull'), 1, reason: t);
      }
    });
  });
}
