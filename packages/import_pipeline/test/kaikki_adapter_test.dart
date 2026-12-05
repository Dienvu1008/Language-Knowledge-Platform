import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

SourceConfig _config() => SourceConfig(
      sourceName: 'kaikki',
      datasetVersion: '2024-01-01',
      languageCode: LanguageCode('en'),
      importTimestamp: DateTime.utc(2024, 1, 2),
      inputPath: 'test/fixtures/kaikki_sample.jsonl',
    );

void main() {
  late List<RawRecord> records;
  setUpAll(() async {
    records = await KaikkiAdapter().read(_config()).toList();
  });

  Iterable<RawRecord> of(String type) =>
      records.where((r) => r.entityType == type);

  test('manifest entry has CC-BY-SA-4.0 and attribution; passes license gate', () {
    expect(kaikkiLicenseEntry.licenseId, 'CC-BY-SA-4.0');
    expect(kaikkiLicenseEntry.attributionText, contains('Wiktionary'));
    expect(kaikkiLicenseEntry.attributionText, contains('Wiktextract'));
    expect(checkLicense(kaikkiLicenseManifest, KaikkiAdapter().sourceName).isAccepted,
        isTrue);
  });

  test('maps lexemes, skipping entries without a word', () {
    expect(of('lexeme').map((r) => '${r.fields['lemma']}/${r.fields['partOfSpeech']}'),
        ['house/noun', 'water/noun', 'water/verb', 'run/verb']);
    expect(of('lexeme').first.languageCode, LanguageCode('en'));
  });

  test('maps senses, skipping glossless senses', () {
    final senses = of('wordSense').toList();
    expect(senses.map((r) => r.fields['definitionText']), [
      'A structure built for human habitation.',
      'A dynasty.',
      'A clear liquid.; Drinkable liquid.',
      'To pour water on.',
    ]);
    expect(senses.first.fields['senseOrder'], 0);
  });

  test('dedupes IPA and ignores audio-only sounds; no audio reference', () {
    final p = of('pronunciation').toList();
    expect(p.length, 2);
    expect(p.first.fields['region'], 'UK');
    expect(p.first.fields.containsKey('audioAssetReference'), isFalse);
  });

  test('maps examples, skipping empty text', () {
    expect(of('exampleSentence').map((r) => r.fields['text']),
        ['They bought a house by the sea.', 'I drank a glass of water.']);
  });

  test('keeps only Vietnamese translations; links sense when known', () {
    final t = of('translation').toList();
    expect(t.map((r) => r.fields['targetText']),
        ['nhà', 'căn nhà', 'gia tộc', 'nước', 'tưới']);
    expect(t.every((r) => r.fields['targetLanguageCode'] == 'vi'), isTrue);
    expect(t[0].fields['wordSenseKey'], 'en/house/noun#s0');
    expect(t[1].fields['wordSenseKey'], 'en/house/noun#s0');
    expect(t[2].fields.containsKey('wordSenseKey'), isFalse);
    expect(t[2].fields['lexemeKey'], 'en/house/noun');
    expect(t[3].fields['wordSenseKey'], 'en/water/noun#s0');
  });

  test('source record keys are unique', () {
    final keys = records.map((r) => '${r.entityType}|${r.sourceRecordKey}');
    expect(keys.toSet().length, records.length);
  });

  test('records pass the full pipeline with provenance and valid entities',
      () async {
    final result = await ImportPipeline(
      licenseManifest: kaikkiLicenseManifest,
      stages: standardStages(),
    ).run(adapters: [KaikkiAdapter()], configs: {'kaikki': _config()});
    expect(result.validationReport.map((e) => e.violatedConstraint), isEmpty);
    expect(result.records.length, records.length);
    for (final r in result.records) {
      expect(r.provenance.licenseId, 'CC-BY-SA-4.0');
      expect(r.provenance.attributionText, kaikkiLicenseEntry.attributionText);
      expect(r.provenance.sourceName, 'kaikki');
    }
  });
}
