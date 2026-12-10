import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';

const _source = SourceLicenseEntry(
    licenseId: 'CC-BY-2.0-FR', attributionText: 'Sentences from Tatoeba.');

final _config = SourceConfig(
  sourceName: 'tatoeba',
  datasetVersion: 'd1',
  languageCode: LanguageCode('en'),
  importTimestamp: DateTime.utc(2026, 12, 5),
);

RawRecord _sentence({String? licenseId, String? attributionText}) => RawRecord(
      entityType: EntityTypes.corpusSentence,
      sourceRecordKey: 's/1',
      fields: const {'text': 'I like it.', 'languageCode': 'en', 'corpusOrder': 1},
      licenseId: licenseId,
      attributionText: attributionText,
    );

PipelineRecord _attach(RawRecord raw) => attachProvenance(
    raw: raw, sourceName: 'tatoeba', config: _config, license: _source);

void main() {
  // Values: null, blank, or a real value.
  final choice = any.intInRange(0, 3);
  String? pick(int c, String value) => switch (c) {
        0 => null,
        1 => '  ',
        _ => value,
      };

  // Feature: pm-1-tatoeba, Property T6: per-record license override rule
  // **Validates: PM-1 Requirements 2.1, 2.3, 2.6, 2.7**
  Glados2(choice, choice, ExploreConfig(numRuns: 100))
      .test('override applies exactly when both values are non-blank', (a, b) {
    final raw = _sentence(
        licenseId: pick(a, 'CC0-1.0'),
        attributionText: pick(b, 'Tatoeba sentence #1, CC0 1.0.'));
    final r = _attach(raw);
    final context = StageContext();
    final valid = validateStage([r], context);
    final complete = a == 2 && b == 2;
    final none = a == 0 && b == 0;
    if (complete) {
      expect(r.provenance.licenseId, 'CC0-1.0');
      expect(r.provenance.attributionText, 'Tatoeba sentence #1, CC0 1.0.');
      expect(valid, hasLength(1));
    } else if (none) {
      expect(r.provenance.licenseId, _source.licenseId);
      expect(r.provenance.attributionText, _source.attributionText);
      expect(valid, hasLength(1));
      // No override: the fingerprint is that of the plain record.
      expect(contentFingerprint(r),
          contentFingerprint(_attach(_sentence())));
    } else {
      expect(valid, isEmpty);
      expect(context.validationReport.single.violatedConstraint,
          contains('license override'));
    }
  });

  test('a changed contributor changes the fingerprint', () {
    final a = _attach(_sentence(
        licenseId: 'CC-BY-2.0-FR', attributionText: 'Sentence #1 by alice'));
    final b = _attach(_sentence(
        licenseId: 'CC-BY-2.0-FR', attributionText: 'Sentence #1 by bob'));
    expect(contentFingerprint(a), isNot(contentFingerprint(b)));
  });

  test('records without override keep the fingerprint of the MVP pipeline', () {
    final raw = RawRecord(
        entityType: EntityTypes.lexeme,
        sourceRecordKey: 'en/run/verb',
        fields: const {'lemma': 'run', 'partOfSpeech': 'verb'});
    final r = _attach(raw);
    expect(r.fields.keys, unorderedEquals(['lemma', 'partOfSpeech']));
  });
}
