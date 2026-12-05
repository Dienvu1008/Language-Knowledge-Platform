import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

class _Adapter implements ImportAdapter {
  @override
  String get sourceName => 'stub';
  @override
  Stream<RawRecord> read(SourceConfig config) => Stream.fromIterable(const [
        RawRecord(
            entityType: 'lexeme',
            sourceRecordKey: 'b',
            fields: {'lemma': 'nhà', 'partOfSpeech': 'noun'}),
        RawRecord(
            entityType: 'lexeme',
            sourceRecordKey: 'a',
            fields: {'lemma': 'cat', 'partOfSpeech': 'noun'}),
        RawRecord(
            entityType: 'wordSense',
            sourceRecordKey: 's1',
            fields: {
              'lexemeKey': 'a',
              'definitionText': 'a small feline',
              'senseOrder': 0
            }),
        RawRecord(
            entityType: 'translation',
            sourceRecordKey: 't1',
            fields: {
              'wordSenseKey': 's1',
              'targetText': 'mèo',
              'targetLanguageCode': 'vi'
            }),
      ]);
}

Future<PublishResult> _publish(Directory out, {Map<String, String>? remap}) async {
  PublishResult? result;
  final r = await ImportPipeline(
    licenseManifest: const SourceLicenseManifest({
      'stub': SourceLicenseEntry(licenseId: 'CC-BY-SA-4.0', attributionText: 'x'),
    }),
    stages: standardStages(
      publish: publishStage(
        PublishConfig(
          outputDirectory: out,
          version: '1.0.0',
          publishedAt: DateTime.utc(2024, 6, 1),
          idRemap: remap ?? const {},
        ),
        onPublished: (p) => result = p,
      ),
    ),
  ).run(adapters: [
    _Adapter()
  ], configs: {
    'stub': SourceConfig(
      sourceName: 'stub',
      datasetVersion: 'v1',
      languageCode: LanguageCode('en'),
      importTimestamp: DateTime.utc(2024, 1, 2),
    ),
  });
  expect(r.records, isNotEmpty);
  return result!;
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('publish_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('publishes database, FTS tables, manifest with checksum and counts',
      () async {
    final p = await _publish(Directory('${tmp.path}/a'));
    final m = jsonDecode(p.manifestFile.readAsStringSync()) as Map;
    expect(m['version'], '1.0.0');
    expect(m['checksum'], sha256.convert(p.databaseFile.readAsBytesSync()).toString());
    expect((m['counts'] as Map)['lexeme'], 2);
    expect((m['counts'] as Map)['wordSense'], 1);
    expect((m['counts'] as Map)['translation'], 1);

    final db = sqlite.sqlite3.open(p.databaseFile.path, mode: sqlite.OpenMode.readOnly);
    addTearDown(db.dispose);
    final ids = db.select('SELECT stable_id FROM lexeme').map((r) => r.columnAt(0)).toList();
    expect(db.select('SELECT count(*) FROM lexeme_fts').first.columnAt(0), 2);
    expect(db.select("SELECT count(*) FROM lemma_trigram WHERE lemma_trigram MATCH 'cat'").first.columnAt(0), 1);
    expect(db.select("SELECT count(*) FROM definition_fts WHERE definition_fts MATCH 'feline'").first.columnAt(0), 1);
    expect(db.select("SELECT count(*) FROM translation_fts WHERE translation_fts MATCH 'mèo'").first.columnAt(0), 1);
    expect(ids.length, 2);
    expect(db.select('PRAGMA user_version').first.columnAt(0), 1);
  });

  test('identical inputs give byte-identical output', () async {
    final a = await _publish(Directory('${tmp.path}/a'));
    final b = await _publish(Directory('${tmp.path}/b'));
    expect(a.databaseFile.readAsBytesSync(), b.databaseFile.readAsBytesSync());
    expect(a.checksum, b.checksum);
    expect(a.manifestFile.readAsStringSync(), b.manifestFile.readAsStringSync());
  });

  test('id_remap is written to manifest, table and id_remap.json; bad remap rejected',
      () async {
    final target = stableIdFor('stub', 'lexeme', 'a').value;
    final p = await _publish(Directory('${tmp.path}/a'), remap: {'old-id': target});
    expect((p.manifest['idRemap'] as Map)['old-id'], target);
    expect(jsonDecode(p.idRemapFile.readAsStringSync()), {'old-id': target});
    final db = sqlite.sqlite3.open(p.databaseFile.path, mode: sqlite.OpenMode.readOnly);
    addTearDown(db.dispose);
    expect(db.select('SELECT new_stable_id FROM id_remap').first.columnAt(0), target);

    expect(() => _publish(Directory('${tmp.path}/c'), remap: {'old': 'missing'}),
        throwsArgumentError);
  });
}
