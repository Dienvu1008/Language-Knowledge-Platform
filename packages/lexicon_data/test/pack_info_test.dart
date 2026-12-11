import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:test/test.dart';

Future<void> _insertPackInfo(KnowledgeDatabase db,
    {String id = 'en-ext',
    String lang = 'en',
    String tier = 'ext',
    String deps = '["en-core"]'}) =>
    db.customStatement(
        'INSERT INTO pack_info VALUES (?, ?, ?, ?, ?, ?, ?)',
        [id, '2026.12.10', lang, tier, deps, '2026.12.10', 3]);

PackInfo _ok(Result<PackInfo, DatabaseOpenError> r) => switch (r) {
      Success(:final value) => value,
      Failure(:final error) => fail(error.message),
    };

void main() {
  late KnowledgeDatabase db;
  setUp(() => db = KnowledgeDatabase.inMemory());
  tearDown(() => db.close());

  test('format 3 adds pack_info and keeps user_version 1', () async {
    expect(KnowledgeDatabase.formatVersion, 3);
    expect(await db.hasTable('pack_info'), isTrue);
    expect(db.schemaVersion, 1);
  });

  test('pack_info round trip', () async {
    await _insertPackInfo(db);
    final info = _ok(await PackInfo.read(db));
    expect(
        info,
        PackInfo(
          packId: 'en-ext',
          packVersion: '2026.12.10',
          language: LanguageCode('en'),
          tier: PackTier.ext,
          dependsOn: const ['en-core'],
          sourceRelease: '2026.12.10',
          formatVersion: 3,
        ));
    expect(info.languages, {LanguageCode('en')});
    expect(info.isLegacy, isFalse);
    expect(info.toJson(), {
      'packId': 'en-ext',
      'version': '2026.12.10',
      'language': 'en',
      'tier': 'ext',
      'dependsOn': ['en-core'],
      'sourceRelease': '2026.12.10',
      'formatVersion': 3,
    });
  });

  test('a file without pack rows opens as the legacy pack', () async {
    await db.customStatement(
        "INSERT INTO language VALUES ('en','English'), ('vi','Vietnamese')");
    await db.customStatement("INSERT INTO source_record VALUES "
        "('s','src','CC0','a','en',0,'v','unverified','imported','[]')");
    for (final (id, lang) in [('l1', 'vi'), ('l2', 'en'), ('l3', 'vi')]) {
      await db.customStatement(
          'INSERT INTO lexeme VALUES (?, ?, ?, ?, NULL, ?)',
          [id, id, id, lang, 's']);
    }
    await db.customStatement(
        "INSERT INTO dataset_release VALUES ('2026.12.08', 'c', 0), "
        "('2026.12.10', 'c', 0)");
    final info = _ok(await PackInfo.read(db));
    expect(info.packId, PackInfo.legacyId);
    expect(info.isLegacy, isTrue);
    expect(info.packVersion, '2026.12.10');
    expect(info.language, isNull);
    expect(info.languages, {LanguageCode('en'), LanguageCode('vi')});
    expect(info.formatVersion, 3);
  });

  test('a format 2 file without pack_info is legacy format 2', () async {
    await db.customStatement('DROP TABLE pack_info');
    final info = _ok(await PackInfo.read(db));
    expect(info.packId, PackInfo.legacyId);
    expect(info.formatVersion, 2);
    expect(info.languages, isEmpty);
    expect(info.packVersion, '');
  });

  test('a format 1 file is legacy format 1', () async {
    await db.customStatement('DROP TABLE pack_info');
    await db.customStatement('DROP TABLE example_link');
    expect(_ok(await PackInfo.read(db)).formatVersion, 1);
  });

  group('malformed pack_info is a DatabaseOpenError', () {
    for (final (name, insert) in [
      ('unknown tier', () => _insertPackInfo(db, id: 'en-x', tier: 'x')),
      ('id not <language>-<tier>', () => _insertPackInfo(db, id: 'en')),
      ('bad language', () => _insertPackInfo(db, id: '1-ext', lang: '1')),
      ('bad depends_on', () => _insertPackInfo(db, deps: '{"a":1}')),
      ('two rows', () async {
        await _insertPackInfo(db);
        await _insertPackInfo(db, id: 'en-core', tier: 'core', deps: '[]');
      }),
    ]) {
      test(name, () async {
        await insert();
        expect(await PackInfo.read(db),
            isA<Failure<PackInfo, DatabaseOpenError>>());
      });
    }
  });

  test('dependsOn is sorted and idOf composes', () async {
    await _insertPackInfo(db, deps: '["zz-core","en-core"]');
    expect(_ok(await PackInfo.read(db)).dependsOn, ['en-core', 'zz-core']);
    expect(PackInfo.idOf(LanguageCode('zh-Hant'), PackTier.core),
        'zh-Hant-core');
  });
}
