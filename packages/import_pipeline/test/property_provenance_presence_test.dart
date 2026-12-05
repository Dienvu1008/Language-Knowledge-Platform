import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';

/// Yields one valid record of every entity type that carries provenance.
class _AllTypesAdapter implements ImportAdapter {
  _AllTypesAdapter(this.sourceName);

  @override
  final String sourceName;

  @override
  Stream<RawRecord> read(SourceConfig config) async* {
    yield const RawRecord(
        entityType: 'lexeme',
        sourceRecordKey: 'l1',
        fields: {'lemma': 'house', 'partOfSpeech': 'noun'});
    yield const RawRecord(
        entityType: 'lexeme',
        sourceRecordKey: 'l2',
        fields: {'lemma': 'home', 'partOfSpeech': 'noun'});
    yield const RawRecord(
        entityType: 'wordSense',
        sourceRecordKey: 's1',
        fields: {
          'lexemeKey': 'l1',
          'definitionText': 'A building.',
          'senseOrder': 0,
        });
    yield const RawRecord(
        entityType: 'translation',
        sourceRecordKey: 't1',
        fields: {
          'wordSenseKey': 's1',
          'targetText': 'nhà',
          'targetLanguageCode': 'vi',
        });
    yield const RawRecord(
        entityType: 'pronunciation',
        sourceRecordKey: 'p1',
        fields: {'lexemeKey': 'l1', 'ipa': '/haʊs/'});
    yield const RawRecord(
        entityType: 'exampleSentence',
        sourceRecordKey: 'e1',
        fields: {'wordSenseKey': 's1', 'text': 'A house by the sea.'});
    yield const RawRecord(
        entityType: 'wordRelation',
        sourceRecordKey: 'r1',
        fields: {
          'fromLexemeKey': 'l1',
          'toLexemeKey': 'l2',
          'relationType': 'synonym',
        });
  }
}

const _languages = ['en', 'vi', 'fr', 'zh-Hant', 'pt-BR'];

void main() {
  final config = ExploreConfig(numRuns: 100);

  // Feature: language-knowledge-platform, Property 3: Provenance presence
  // **Validates: Requirements 2.1, 2.2**
  Glados3<String, String, String>(
    any.nonEmptyLetterOrDigits,
    any.nonEmptyLetterOrDigits,
    any.nonEmptyLetterOrDigits,
    config,
  ).test(
    'every record produced carries a fully populated Provenance_Record',
    (source, license, attribution) async {
      final version = 'v-$license';
      final lang = LanguageCode(
          _languages[(source.length + attribution.length) % _languages.length]);
      final timestamp = DateTime.utc(2024, 1, 1 + source.length % 28);
      final cfg = SourceConfig(
        sourceName: source,
        datasetVersion: version,
        languageCode: lang,
        importTimestamp: timestamp,
      );

      final result = await ImportPipeline(
        licenseManifest: SourceLicenseManifest({
          source: SourceLicenseEntry(
              licenseId: license, attributionText: attribution),
        }),
        stages: standardStages(),
      ).run(adapters: [_AllTypesAdapter(source)], configs: {source: cfg});

      expect(result.validationReport.map((e) => e.violatedConstraint), isEmpty);
      expect(result.records.map((r) => r.entityType).toSet(), {
        'lexeme',
        'wordSense',
        'translation',
        'pronunciation',
        'exampleSentence',
        'wordRelation',
      });
      for (final r in result.records) {
        final p = r.provenance;
        expect(p.sourceName, source);
        expect(p.licenseId, license);
        expect(p.attributionText, attribution);
        expect(p.languageCode, lang);
        expect(p.importTimestamp, timestamp);
        expect(p.datasetVersion, version);
        expect(p.verificationStatus, isA<VerificationStatus>());
        expect(p.contentOrigin, ContentOrigin.imported);
        expect(p.sourceName.trim(), isNotEmpty);
        expect(p.licenseId.trim(), isNotEmpty);
        expect(p.attributionText.trim(), isNotEmpty);
        expect(p.datasetVersion.trim(), isNotEmpty);
      }
    },
  );
}
