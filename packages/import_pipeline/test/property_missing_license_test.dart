import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';

class _CountingAdapter implements ImportAdapter {
  _CountingAdapter(this.sourceName);
  @override
  final String sourceName;
  int reads = 0;

  @override
  Stream<RawRecord> read(SourceConfig config) async* {
    reads++;
    yield const RawRecord(
        entityType: 'lexeme', sourceRecordKey: 'a', fields: {'lemma': 'a'});
  }
}

SourceConfig _config(String name) => SourceConfig(
      sourceName: name,
      datasetVersion: '2024-01-01',
      languageCode: LanguageCode('en'),
      importTimestamp: DateTime.utc(2024, 1, 2),
    );

/// Builds a manifest whose entry for [name] lacks a license id, in one of
/// several ways selected by [variant]. Returns null for "no entry at all".
SourceLicenseEntry? _entryLackingLicense(
    int variant, String blank, String attribution) {
  switch (variant) {
    case 0:
      return null;
    case 1:
      return SourceLicenseEntry(attributionText: attribution);
    case 2:
      return SourceLicenseEntry(
          licenseId: ' ' * blank.length, attributionText: attribution);
    default:
      return const SourceLicenseEntry();
  }
}

void main() {
  // Feature: language-knowledge-platform, Property 4: Missing license rejects import
  // **Validates: Requirements 2.4, 4.13, 4.14**
  Glados3(any.intInRange(0, 4), any.nonEmptyLetters, any.letters,
          ExploreConfig(numRuns: 100))
      .test('source without a license id is rejected and yields no records',
          (variant, name, text) async {
    final entry = _entryLackingLicense(variant, text, 'Attribution $text');
    final adapter = _CountingAdapter(name);
    final pipeline = ImportPipeline(
        licenseManifest:
            SourceLicenseManifest({if (entry != null) name: entry}));

    final result =
        await pipeline.run(adapters: [adapter], configs: {name: _config(name)});

    expect(result.records, isEmpty);
    expect(adapter.reads, 0);
    expect(result.rejections, hasLength(1));
    expect(result.rejections.single.sourceName, name);
    expect(result.rejections.single.reason.toLowerCase(), contains('license'));
  });
}
