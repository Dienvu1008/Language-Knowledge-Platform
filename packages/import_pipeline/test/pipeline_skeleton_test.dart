import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

class _StubAdapter implements ImportAdapter {
  _StubAdapter(this.sourceName);
  @override
  final String sourceName;
  int reads = 0;

  @override
  Stream<RawRecord> read(SourceConfig config) async* {
    reads++;
    yield const RawRecord(
        entityType: 'lexeme', sourceRecordKey: 'a', fields: {'lemma': 'a'});
    yield RawRecord(
        entityType: 'lexeme',
        sourceRecordKey: 'b',
        fields: const {'lemma': 'b'},
        languageCode: LanguageCode('vi'));
  }
}

SourceConfig _config(String name) => SourceConfig(
      sourceName: name,
      datasetVersion: '2024-01-01',
      languageCode: LanguageCode('en'),
      importTimestamp: DateTime.utc(2024, 1, 2),
    );

void main() {
  const good = SourceLicenseEntry(
      licenseId: 'CC-BY-SA-4.0', attributionText: 'Wiktionary contributors');

  test('runs stages in order and attaches provenance to every record', () async {
    final adapter = _StubAdapter('stub');
    final pipeline = ImportPipeline(
        licenseManifest: const SourceLicenseManifest({'stub': good}));
    final result = await pipeline
        .run(adapters: [adapter], configs: {'stub': _config('stub')});

    expect(result.stagesRun, PipelineStage.ordered);
    expect(result.rejections, isEmpty);
    expect(result.records, hasLength(2));
    for (final r in result.records) {
      expect(r.provenance.sourceName, 'stub');
      expect(r.provenance.datasetVersion, '2024-01-01');
      expect(r.provenance.licenseId, 'CC-BY-SA-4.0');
      expect(r.provenance.attributionText, 'Wiktionary contributors');
      expect(r.provenance.contentOrigin, ContentOrigin.imported);
    }
    expect(result.records[0].provenance.languageCode, LanguageCode('en'));
    expect(result.records[1].provenance.languageCode, LanguageCode('vi'));
  });

  for (final entry in {
    'no entry': null,
    'missing license': const SourceLicenseEntry(attributionText: 'x'),
    'blank license':
        const SourceLicenseEntry(licenseId: ' ', attributionText: 'x'),
    'missing attribution': const SourceLicenseEntry(licenseId: 'MIT'),
  }.entries) {
    test('license gate rejects source: ${entry.key}', () async {
      final adapter = _StubAdapter('stub');
      final pipeline = ImportPipeline(
          licenseManifest: SourceLicenseManifest(
              {if (entry.value != null) 'stub': entry.value!}));
      final result = await pipeline
          .run(adapters: [adapter], configs: {'stub': _config('stub')});
      expect(result.records, isEmpty);
      expect(result.rejections.single.sourceName, 'stub');
      expect(adapter.reads, 0);
    });
  }

  test('rejected source does not block accepted source', () async {
    final pipeline = ImportPipeline(
        licenseManifest: const SourceLicenseManifest({'ok': good}));
    final result = await pipeline.run(
      adapters: [_StubAdapter('bad'), _StubAdapter('ok')],
      configs: {'bad': _config('bad'), 'ok': _config('ok')},
    );
    expect(result.records, hasLength(2));
    expect(result.records.every((r) => r.provenance.sourceName == 'ok'), isTrue);
    expect(result.rejections.single.sourceName, 'bad');
  });

  test('custom stage functions plug in without changing order', () async {
    final order = <String>[];
    StageFunction mark(String n) => (rs, _) {
          order.add(n);
          return rs;
        };
    final pipeline = ImportPipeline(
      licenseManifest: const SourceLicenseManifest({'stub': good}),
      stages: PipelineStages(
        normalize: mark('normalize'),
        validate: mark('validate'),
        enrich: mark('enrich'),
        qualityReview: mark('qualityReview'),
        publish: mark('publish'),
      ),
    );
    await pipeline
        .run(adapters: [_StubAdapter('stub')], configs: {'stub': _config('stub')});
    expect(order,
        ['normalize', 'validate', 'enrich', 'qualityReview', 'publish']);
  });
}
