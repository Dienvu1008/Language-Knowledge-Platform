import 'dart:convert';
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

import '../bin/import.dart' as cli;

const _fixture = 'test/fixtures/kaikki_sample.jsonl';

SourceConfig _config() => SourceConfig(
      sourceName: 'kaikki',
      datasetVersion: '2024-01-01',
      languageCode: LanguageCode('en'),
      importTimestamp: DateTime.utc(2024, 1, 2),
      inputPath: _fixture,
    );

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('fixture_import'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('Kaikki fixture: release content, provenance, manifest, report',
      () async {
    PublishResult? published;
    final result = await ImportPipeline(
      licenseManifest: kaikkiLicenseManifest,
      stages: standardStages(
        publish: publishStage(
          PublishConfig(
            outputDirectory: Directory('${tmp.path}/out'),
            version: '2024.06.01',
            publishedAt: DateTime.utc(2024, 6, 1),
          ),
          onPublished: (p) => published = p,
        ),
      ),
    ).run(adapters: [KaikkiAdapter()], configs: {'kaikki': _config()});

    // Validation report: the fixture is fully valid; nothing is excluded.
    expect(result.rejections, isEmpty);
    expect(result.validationReport, isEmpty);

    // Manifest counts.
    final p = published!;
    final counts = p.manifest['counts'] as Map;
    expect(counts['lexeme'], 4);
    expect(counts['wordSense'], 4);
    expect(counts['pronunciation'], 2);
    expect(counts['exampleSentence'], 2);
    expect(counts['translation'], 5);
    expect(p.manifest['version'], '2024.06.01');
    expect(p.manifest['checksum'], p.checksum);
    expect(jsonDecode(p.manifestFile.readAsStringSync()), p.manifest);

    // Dataset_Release content and provenance.
    final db = sqlite.sqlite3
        .open(p.databaseFile.path, mode: sqlite.OpenMode.readOnly);
    addTearDown(db.dispose);
    final lemmas = db
        .select('SELECT lemma, part_of_speech FROM lexeme ORDER BY lemma, '
            'part_of_speech')
        .map((r) => '${r.columnAt(0)}/${r.columnAt(1)}')
        .toList();
    expect(lemmas, ['house/noun', 'run/verb', 'water/noun', 'water/verb']);
    expect(
        db
            .select("SELECT count(*) FROM word_sense WHERE definition_text = "
                "'A structure built for human habitation.'")
            .first.columnAt(0),
        1);
    expect(
        db
            .select("SELECT count(*) FROM translation WHERE target_language_code = 'vi'")
            .first.columnAt(0),
        5);
    expect(
        db
            .select("SELECT count(*) FROM translation WHERE sense_unknown = 1")
            .first.columnAt(0),
        2);

    final sources = db.select('SELECT source_name, license_id, '
        'attribution_text, dataset_version, import_timestamp FROM source_record');
    expect(sources, isNotEmpty);
    for (final s in sources) {
      expect(s['source_name'], 'kaikki');
      expect(s['license_id'], 'CC-BY-SA-4.0');
      expect(s['attribution_text'], kaikkiLicenseEntry.attributionText);
      expect(s['dataset_version'], '2024-01-01');
      expect(s['import_timestamp'], DateTime.utc(2024, 1, 2).millisecondsSinceEpoch ~/ 1000);
    }
    // Every content row references a source record.
    for (final t in [
      'lexeme',
      'word_sense',
      'translation',
      'pronunciation',
      'example_sentence'
    ]) {
      expect(
          db
              .select('SELECT count(*) FROM $t WHERE source_record_id NOT IN '
                  '(SELECT id FROM source_record)')
              .first.columnAt(0),
          0,
          reason: t);
    }
  });

  group('runImportCli with the registered kaikki adapter', () {
    File writeConfig({String? adapter, Map<String, Object?>? license}) {
      return File('${tmp.path}/build.json')
        ..writeAsStringSync(jsonEncode({
          'version': '2024.06.01',
          'publishedAt': '2024-06-01T00:00:00Z',
          'sources': [
            {
              'adapter': adapter ?? 'kaikki',
              'datasetVersion': '2024-01-01',
              'languageCode': 'en',
              'importTimestamp': '2024-01-02T00:00:00Z',
              'inputPath': _fixture,
              'license': license ??
                  {
                    'licenseId': kaikkiLicenseEntry.licenseId,
                    'attributionText': kaikkiLicenseEntry.attributionText,
                  },
            }
          ],
        }));
    }

    test('registry exposes kaikki', () {
      expect(cli.adapters.keys, contains('kaikki'));
      expect(cli.adapters['kaikki']!(const {}).sourceName, 'kaikki');
      expect(
          cli.adapters['kaikki']!(const {'sourceName': 'kaikki-viwiktionary'})
              .sourceName,
          'kaikki-viwiktionary');
    });

    test('imports the fixture and writes the release', () async {
      final cfg = writeConfig();
      final out = StringBuffer(), err = StringBuffer();
      final code = await runImportCli(
          ['--config', cfg.path, '--out', '${tmp.path}/rel'],
          adapters: cli.adapters, out: out, err: err);
      expect(code, 0, reason: err.toString());
      expect(out.toString(), contains('Published'));
      final manifest = jsonDecode(
              File('${tmp.path}/rel/release_manifest.json').readAsStringSync())
          as Map;
      expect((manifest['counts'] as Map)['lexeme'], 4);
      expect(err.toString(), isNot(contains('Excluded')));
    });

    test('a missing license is rejected and no records are published', () async {
      final cfg = writeConfig(license: const {});
      final out = StringBuffer(), err = StringBuffer();
      final code = await runImportCli(
          ['--config', cfg.path, '--out', '${tmp.path}/rel2'],
          adapters: cli.adapters, out: out, err: err);
      expect(err.toString(), contains('Rejected source'));
      expect(code, 0);
      final manifest = jsonDecode(
              File('${tmp.path}/rel2/release_manifest.json').readAsStringSync())
          as Map;
      expect((manifest['counts'] as Map)['lexeme'], 0);
    });
  });
}

