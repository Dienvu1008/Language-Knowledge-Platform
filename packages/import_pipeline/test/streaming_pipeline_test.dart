import 'dart:io';
import 'dart:math';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

const _license = SourceLicenseEntry(licenseId: 'CC0-1.0', attributionText: 'test');
final _manifest = SourceLicenseManifest(const {'stub': _license});

/// One dictionary entry: a lexeme followed by its dependent records.
List<RawRecord> _entry(String word, {String? changedGloss, int senses = 2}) {
  final key = 'en/$word';
  return [
    RawRecord(
        entityType: EntityTypes.lexeme,
        sourceRecordKey: key,
        fields: {'lemma': word, 'partOfSpeech': 'noun'}),
    for (var s = 0; s < senses; s++) ...[
      RawRecord(
          entityType: EntityTypes.wordSense,
          sourceRecordKey: '$key#s$s',
          fields: {
            'lexemeKey': key,
            'definitionText': changedGloss ?? 'meaning $s of $word',
            'definitionLanguageCode': 'en',
            'senseOrder': s,
          }),
      RawRecord(
          entityType: EntityTypes.translation,
          sourceRecordKey: '$key#t$s',
          fields: {
            'wordSenseKey': '$key#s$s',
            'targetText': 'nghĩa $s của $word',
            'targetLanguageCode': 'vi',
          }),
    ],
  ];
}

final class _StubAdapter implements ImportAdapter {
  _StubAdapter(this.records);
  final List<RawRecord> records;
  @override
  String get sourceName => 'stub';
  @override
  Stream<RawRecord> read(SourceConfig config) => Stream.fromIterable(records);
}

SourceConfig _config() => SourceConfig(
      sourceName: 'stub',
      datasetVersion: 'd1',
      languageCode: LanguageCode('en'),
      importTimestamp: DateTime.utc(2026, 1, 1),
    );

PublishConfig _publish(String dir, {String version = 'v1'}) => PublishConfig(
      outputDirectory: Directory(dir),
      version: version,
      publishedAt: DateTime.utc(2026, 1, 2),
    );

Future<StreamingRunResult> _run(List<RawRecord> records, String dir,
        {int batchSize = 20000,
        String version = 'v1',
        PreviousReleaseLookup? previous}) =>
    StreamingImportPipeline(
      licenseManifest: _manifest,
      publishConfig: _publish(dir, version: version),
      batchSize: batchSize,
      previous: previous,
    ).run(adapters: [_StubAdapter(records)], configs: {'stub': _config()});

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('lkp_stream_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  final words = [for (var i = 0; i < 40; i++) 'word$i'];
  List<RawRecord> entries(List<String> ws) => [for (final w in ws) ..._entry(w)];

  test('release bytes do not depend on batch size or entry order', () async {
    final shuffled = [...words]..shuffle(Random(7));
    final a = await _run(entries(words), '${tmp.path}/a', batchSize: 20000);
    final b = await _run(entries(shuffled), '${tmp.path}/b', batchSize: 1);
    final c = await _run(entries(shuffled), '${tmp.path}/c', batchSize: 7);
    for (final other in [b, c]) {
      expect(other.published.databaseFile.readAsBytesSync(),
          a.published.databaseFile.readAsBytesSync());
      expect(other.published.manifestFile.readAsStringSync(),
          a.published.manifestFile.readAsStringSync());
      expect(other.published.historyFile.readAsBytesSync(),
          a.published.historyFile.readAsBytesSync());
    }
    expect(a.excludedCount, 0);
    expect(a.stagesRun, PipelineStage.ordered);
    // The staging database is removed after publishing.
    expect(
        Directory('${tmp.path}/a')
            .listSync()
            .where((e) => e.path.contains('.staging_')),
        isEmpty);
  });

  test('publishes the same content as the in-memory pipeline', () async {
    final streaming = await _run(entries(words), '${tmp.path}/s', batchSize: 5);
    final memory = await ImportPipeline(
      licenseManifest: _manifest,
      stages: standardStages(
          publish: publishStage(_publish('${tmp.path}/m'))),
    ).run(adapters: [_StubAdapter(entries(words))], configs: {'stub': _config()});
    expect(memory.validationReport, isEmpty);

    final mManifest = File('${tmp.path}/m/release_manifest.json').readAsStringSync();
    expect(streaming.published.manifest['counts'],
        containsPair('lexeme', words.length));
    expect(mManifest, contains('"lexeme": ${words.length}'));

    List<List<Object?>> dump(String path, String sql) {
      final db = sqlite3.open(path, mode: OpenMode.readOnly);
      try {
        return [for (final r in db.select(sql)) r.values];
      } finally {
        db.dispose();
      }
    }

    final mDb = '${tmp.path}/m/knowledge_v1.sqlite';
    final sDb = streaming.published.databaseFile.path;
    for (final sql in [
      'SELECT * FROM lexeme ORDER BY stable_id',
      'SELECT * FROM word_sense ORDER BY stable_id',
      'SELECT * FROM translation ORDER BY stable_id',
      'SELECT * FROM source_record ORDER BY id',
      'SELECT * FROM language ORDER BY code',
      'SELECT * FROM dataset_release',
      'SELECT stable_id, lemma FROM lexeme_fts ORDER BY stable_id',
      'SELECT stable_id, folded_text FROM translation_fts ORDER BY stable_id',
    ]) {
      expect(dump(sDb, sql), dump(mDb, sql), reason: sql);
    }
  });

  test('references resolve across batch boundaries', () async {
    // Batch size 1 cuts before every lexeme; senses then follow their lexeme
    // in the same batch, but a sense placed after a later lexeme must still
    // resolve against an earlier batch.
    final records = [
      ..._entry('alpha', senses: 1).take(1), // lexeme alpha only
      ..._entry('beta'),
      ..._entry('alpha', senses: 1).skip(1), // alpha's sense, next batch
    ];
    final r = await _run(records, '${tmp.path}/x', batchSize: 1);
    expect(r.excludedCount, 0);
    expect(r.published.manifest['counts'], containsPair('wordSense', 3));
  });

  test('a record repeated in a later batch is excluded and reported', () async {
    final records = [..._entry('alpha'), ..._entry('beta'), ..._entry('alpha')];
    final r = await _run(records, '${tmp.path}/d', batchSize: 1);
    expect(r.published.manifest['counts'], containsPair('lexeme', 2));
    expect(r.excludedCount, _entry('alpha').length);
    expect(r.validationSample.first.violatedConstraint, contains('duplicate'));
    expect(r.validationReportFile.readAsLinesSync(), hasLength(r.excludedCount));
  });

  test('an invalid record is excluded and written to the report file', () async {
    final records = [
      ..._entry('alpha'),
      const RawRecord(
          entityType: EntityTypes.wordSense,
          sourceRecordKey: 'orphan#s0',
          fields: {
            'lexemeKey': 'missing',
            'definitionText': 'x',
            'senseOrder': 0,
          }),
    ];
    final r = await _run(records, '${tmp.path}/i', batchSize: 2);
    expect(r.excludedCount, 1);
    expect(r.validationReportFile.readAsStringSync(), contains('references unknown'));
  });

  test('update history is carried over from release_history.sqlite', () async {
    final v1 = await _run(entries(['alpha', 'beta']), '${tmp.path}/v1');
    final previous = SqlitePreviousRelease(v1.published.historyFile);
    try {
      final v2 = await _run(
          [..._entry('alpha', changedGloss: 'new meaning'), ..._entry('beta')],
          '${tmp.path}/v2',
          version: 'v2',
          previous: previous);
      final db = sqlite3.open(v2.published.databaseFile.path,
          mode: OpenMode.readOnly);
      try {
        final changed = db.select(
            "SELECT s.update_history FROM word_sense w JOIN source_record s "
            "ON s.id = w.source_record_id WHERE w.definition_text = 'new meaning'");
        expect(changed, hasLength(2));
        for (final row in changed) {
          expect(row.columnAt(0) as String, contains('"datasetVersion":"d1"'));
        }
        final unchanged = db.select(
            "SELECT s.update_history FROM lexeme l JOIN source_record s "
            "ON s.id = l.source_record_id WHERE l.lemma = 'beta'");
        expect(unchanged.single.columnAt(0), '[]');
      } finally {
        db.dispose();
      }
    } finally {
      previous.close();
    }
  });
}