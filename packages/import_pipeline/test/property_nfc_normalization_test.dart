import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

/// Text drawn from a pool mixing precomposed, decomposed, combining-mark,
/// Hangul jamo and ASCII code points so NFC actually has work to do.
const _pool = <int>[
  0x61, 0x65, 0x6F, 0x75, 0x20, 0x31, // a e o u space 1
  0x0300, 0x0301, 0x0302, 0x0303, 0x0323, 0x0309, 0x031B, // combining marks
  0x00E9, 0x00EA, 0x1EA5, 0x1EE9, 0x1ED9, 0x0111, // precomposed Vietnamese
  0x1100, 0x1161, 0x11A8, 0xAC00, // Hangul jamo / syllable
  0x212B, 0x00C5, 0x0041, 0x030A, // Angstrom sign, A-ring, A, ring above
  0x1E9B, 0x0323, // compatibility-ish / reorder cases
];

extension _AnyText on Any {
  Generator<String> get unicodeText => any
      .listWithLengthInRange(0, 12, any.intInRange(0, _pool.length))
      .map((ix) => String.fromCharCodes([for (final i in ix) _pool[i]]));
}

PipelineRecord _record(String key, String value, String nested) =>
    PipelineRecord(
      entityType: 'lexeme',
      sourceRecordKey: key,
      fields: {
        'lemma': value,
        'list': [nested],
        'map': {'k': nested},
        'n': 1,
      },
      provenance: ProvenanceRecord(
        sourceName: 'stub',
        licenseId: 'CC-BY-SA-4.0',
        attributionText: 'Wiktionary contributors',
        languageCode: LanguageCode('vi'),
        importTimestamp: DateTime.utc(2024, 1, 2),
        datasetVersion: 'v1',
        verificationStatus: VerificationStatus.unverified,
        contentOrigin: ContentOrigin.imported,
      ),
    );

void main() {
  final config = ExploreConfig(numRuns: 200);

  // Feature: language-knowledge-platform, Property 11: NFC normalization is applied and idempotent
  // **Validates: Requirements 4.5**
  Glados3<String, String, String>(
    any.unicodeText,
    any.unicodeText,
    any.unicodeText,
    config,
  ).test('Normalize output is NFC and re-applying it changes nothing',
      (key, value, nested) {
    final ctx = StageContext();
    final once = normalizeStage([_record(key, value, nested)], ctx);
    final r = once.single;

    expect(r.sourceRecordKey, unorm.nfc(key));
    expect(r.sourceRecordKey, unorm.nfc(r.sourceRecordKey));
    expect(r.fields['lemma'], unorm.nfc(value));
    expect((r.fields['list']! as List).single, unorm.nfc(nested));
    expect((r.fields['map']! as Map)['k'], unorm.nfc(nested));
    expect(r.fields['n'], 1);

    final twice = normalizeStage(once, ctx).single;
    expect(twice.sourceRecordKey, r.sourceRecordKey);
    expect(twice.fields, r.fields);
  });

  // Feature: language-knowledge-platform, Property 11: NFC normalization is applied and idempotent
  // **Validates: Requirements 4.5**
  Glados(any.unicodeText, config)
      .test('nfc is idempotent and equals the reference NFC', (s) {
    expect(nfc(nfc(s)), nfc(s));
    expect(nfc(s), unorm.nfc(s));
  });
}
