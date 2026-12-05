import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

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

SourceConfig _config([String version = 'v1']) => SourceConfig(
      sourceName: 'stub',
      datasetVersion: version,
      languageCode: LanguageCode('vi'),
      importTimestamp: DateTime.utc(2024, 1, 2),
    );

Future<PipelineResult> _run(List<RawRecord> raws,
    {PipelineStages? stages, String version = 'v1'}) {
  return ImportPipeline(
    licenseManifest: const SourceLicenseManifest({'stub': _license}),
    stages: stages ?? standardStages(),
  ).run(adapters: [_Adapter(raws)], configs: {'stub': _config(version)});
}

RawRecord _lexeme(String key, String lemma) => RawRecord(
    entityType: 'lexeme',
    sourceRecordKey: key,
    fields: {'lemma': lemma, 'partOfSpeech': 'noun'});

void main() {
  test('Normalize applies NFC to fields and keys', () async {
    final decomposed = 'e\u0302'; // e + combining circumflex
    final result = await _run([_lexeme('k$decomposed', 'v$decomposed')],
        stages: const PipelineStages(normalize: normalizeStage));
    expect(result.records.single.fields['lemma'], 'v\u00EA');
    expect(result.records.single.sourceRecordKey, 'k\u00EA');
  });

  test('Validate excludes violators and reports record and constraint',
      () async {
    final result = await _run([
      _lexeme('ok', 'nhà'),
      _lexeme('bad', '  '),
      const RawRecord(
          entityType: 'wordSense',
          sourceRecordKey: 's1',
          fields: {
            'lexemeKey': 'missing',
            'definitionText': 'house',
            'senseOrder': 0
          }),
      const RawRecord(
          entityType: 'translation',
          sourceRecordKey: 't1',
          fields: {
            'lexemeKey': 'ok',
            'wordSenseKey': 'also',
            'targetText': 'house',
            'targetLanguageCode': 'en'
          }),
    ]);
    expect(result.records.map((r) => r.sourceRecordKey), ['ok']);
    final reported = result.validationReport;
    expect(reported, hasLength(3));
    expect(reported[0].recordId,
        stableIdFor('stub', 'lexeme', 'bad').value);
    expect(reported[0].violatedConstraint, contains('lemma'));
    expect(reported.map((e) => e.violatedConstraint).join('\n'),
        allOf(contains('references unknown'), contains('exactly one')));
  });

  test('Enrich adds folded text and deterministic ids with its own provenance',
      () async {
    final raws = [
      _lexeme('l1', 'Đường'),
      const RawRecord(
          entityType: 'translation',
          sourceRecordKey: 't1',
          fields: {
            'lexemeKey': 'l1',
            'targetText': 'Road',
            'targetLanguageCode': 'en'
          }),
    ];
    const policy = EnrichmentPolicy(
        contentOrigin: ContentOrigin.humanAuthored,
        verificationStatus: VerificationStatus.needsReview);
    final a = await _run(raws, stages: standardStages(policy: policy));
    final b = await _run(raws, stages: standardStages(policy: policy));

    final lexeme = a.records[0];
    expect(lexeme.fields['foldedLemma'], 'duong');
    expect(lexeme.fields['stableId'], stableIdFor('stub', 'lexeme', 'l1').value);
    expect(lexeme.provenance.contentOrigin, ContentOrigin.humanAuthored);
    expect(lexeme.provenance.verificationStatus, VerificationStatus.needsReview);
    expect(a.records[1].fields['foldedTargetText'], 'road');
    expect(a.records[1].fields['lexemeId'], lexeme.fields['stableId']);
    expect([for (final r in a.records) r.fields],
        [for (final r in b.records) r.fields]);
    expect(a.records[0].fields['stableId'],
        matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
  });

  test('uuidV5 matches the RFC 4122 DNS example', () {
    expect(uuidV5('6ba7b810-9dad-11d1-80b4-00c04fd430c8', 'www.example.com'),
        '2ed6657d-e927-568b-95e1-2665a8aea6a2');
  });

  test('update history is appended only when a record changes', () async {
    final v1 = await _run([_lexeme('a', 'nhà'), _lexeme('b', 'xe')]);
    final previous = PreviousRelease.fromRecords(v1.records);

    final v2 = await _run(
      [_lexeme('a', 'nhà'), _lexeme('b', 'xe máy'), _lexeme('c', 'cây')],
      stages: standardStages(previous: previous),
      version: 'v2',
    );
    final byKey = {for (final r in v2.records) r.sourceRecordKey: r};
    expect(byKey['a']!.provenance.updateHistory, isEmpty);
    expect(byKey['c']!.provenance.updateHistory, isEmpty);
    final history = byKey['b']!.provenance.updateHistory;
    expect(history.single.datasetVersion, 'v2');

    // A third release keeps the earlier entry and appends another.
    final v3 = await _run([_lexeme('b', 'xe đạp')],
        stages: standardStages(previous: PreviousRelease.fromRecords(v2.records)),
        version: 'v3');
    expect(v3.records.single.provenance.updateHistory.map((u) => u.datasetVersion),
        ['v2', 'v3']);
  });
}
