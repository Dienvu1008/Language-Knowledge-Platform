import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';

class _Adapter implements ImportAdapter {
  _Adapter(this.records);
  final List<RawRecord> records;
  @override
  String get sourceName => 'stub';
  @override
  Stream<RawRecord> read(SourceConfig config) => Stream.fromIterable(records);
}

const _license = SourceLicenseEntry(
    licenseId: 'CC-BY-SA-4.0', attributionText: 'Wiktionary contributors');

Future<PipelineResult> _run(List<RawRecord> raws) {
  return ImportPipeline(
    licenseManifest: const SourceLicenseManifest({'stub': _license}),
    stages: standardStages(),
  ).run(adapters: [
    _Adapter(raws)
  ], configs: {
    'stub': SourceConfig(
      sourceName: 'stub',
      datasetVersion: 'v1',
      languageCode: LanguageCode('vi'),
      importTimestamp: DateTime.utc(2024, 1, 2),
    )
  });
}

/// Kind 0: valid lexeme. Kind 1: lexeme with blank lemma (violates the
/// non-empty lemma constraint). Kind 2: word sense referencing a lexeme that
/// does not exist (violates referential integrity).
RawRecord _record(int index, int kind) {
  switch (kind) {
    case 0:
      return RawRecord(
          entityType: 'lexeme',
          sourceRecordKey: 'ok$index',
          fields: {'lemma': 'từ$index', 'partOfSpeech': 'noun'});
    case 1:
      return RawRecord(
          entityType: 'lexeme',
          sourceRecordKey: 'blank$index',
          fields: {'lemma': '   ', 'partOfSpeech': 'noun'});
    default:
      return RawRecord(
          entityType: 'wordSense',
          sourceRecordKey: 'orphan$index',
          fields: {
            'lexemeKey': 'missing$index',
            'definitionText': 'def',
            'senseOrder': 0
          });
  }
}

void main() {
  // Feature: language-knowledge-platform, Property 10: Validation excludes and reports constraint violations
  // **Validates: Requirements 4.4**
  Glados(any.listWithLengthInRange(0, 12, any.intInRange(0, 3)),
          ExploreConfig(numRuns: 100))
      .test('violating records are excluded and each is reported exactly once',
          (kinds) async {
    final raws = [
      for (var i = 0; i < kinds.length; i++) _record(i, kinds[i]),
    ];
    final result = await _run(raws);

    final validKeys = [
      for (var i = 0; i < kinds.length; i++)
        if (kinds[i] == 0) 'ok$i',
    ];
    final violating = [
      for (var i = 0; i < kinds.length; i++)
        if (kinds[i] != 0) raws[i],
    ];

    // Published set contains exactly the valid records.
    expect(result.records.map((r) => r.sourceRecordKey).toList(), validKeys);

    // One report entry per violating record, naming the record and constraint.
    final expectedIds = [
      for (final r in violating)
        stableIdFor('stub', r.entityType, r.sourceRecordKey).value,
    ];
    final report = result.validationReport;
    expect(report.map((e) => e.recordId).toList()..sort(),
        (List<String>.of(expectedIds))..sort());
    for (final entry in report) {
      expect(entry.violatedConstraint.trim(), isNotEmpty);
    }
  });
}
