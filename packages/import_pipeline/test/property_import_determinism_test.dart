import 'dart:io';

import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';

class _ListAdapter implements ImportAdapter {
  _ListAdapter(this.records);
  final List<RawRecord> records;
  @override
  String get sourceName => 'stub';
  @override
  Stream<RawRecord> read(SourceConfig config) => Stream.fromIterable(records);
}

/// Builds a lexeme, a sense and a translation per distinct word.
List<RawRecord> _records(List<String> words) {
  final distinct = words.where((w) => w.isNotEmpty).toSet().toList();
  return [
    for (final w in distinct) ...[
      RawRecord(
          entityType: 'lexeme',
          sourceRecordKey: 'lx-$w',
          fields: {'lemma': w, 'partOfSpeech': 'noun'}),
      RawRecord(
          entityType: 'wordSense',
          sourceRecordKey: 's-$w',
          fields: {
            'lexemeKey': 'lx-$w',
            'definitionText': 'meaning of $w',
            'senseOrder': 0
          }),
      RawRecord(
          entityType: 'translation',
          sourceRecordKey: 't-$w',
          fields: {
            'wordSenseKey': 's-$w',
            'targetText': 'dich $w',
            'targetLanguageCode': 'vi'
          }),
    ],
  ];
}

Future<PublishResult> _run(List<RawRecord> raw, Directory out) async {
  PublishResult? result;
  await ImportPipeline(
    licenseManifest: const SourceLicenseManifest({
      'stub': SourceLicenseEntry(licenseId: 'CC-BY-SA-4.0', attributionText: 'x'),
    }),
    stages: standardStages(
      publish: publishStage(
        PublishConfig(
          outputDirectory: out,
          version: '1.0.0',
          publishedAt: DateTime.utc(2024, 6, 1),
        ),
        onPublished: (p) => result = p,
      ),
    ),
  ).run(adapters: [
    _ListAdapter(raw)
  ], configs: {
    'stub': SourceConfig(
      sourceName: 'stub',
      datasetVersion: 'v1',
      languageCode: LanguageCode('en'),
      importTimestamp: DateTime.utc(2024, 1, 2),
    ),
  });
  return result!;
}

void main() {
  late Directory tmp;
  setUpAll(() => tmp = Directory.systemTemp.createTempSync('determinism_prop'));
  tearDownAll(() => tmp.deleteSync(recursive: true));

  // Feature: language-knowledge-platform, Property 9: Import determinism
  // **Validates: Requirements 4.9**
  var n = 0;
  Glados2(
    any.nonEmptyList(any.lowercaseLetters),
    any.int,
    ExploreConfig(numRuns: 100),
  ).test(
    'same inputs (in any order) yield identical database, checksum and manifest',
    (words, seed) async {
      final raw = _records(words);
      if (raw.isEmpty) return;
      final shuffled = [...raw]..shuffle(Random(seed));
      final i = n++;
      final a = await _run(raw, Directory('${tmp.path}/a$i'));
      final b = await _run(shuffled, Directory('${tmp.path}/b$i'));

      expect(a.checksum, b.checksum);
      expect(a.databaseFile.readAsBytesSync(), b.databaseFile.readAsBytesSync());
      expect(a.manifestFile.readAsStringSync(), b.manifestFile.readAsStringSync());
      expect(a.historyFile.readAsStringSync(), b.historyFile.readAsStringSync());

      for (final d in [Directory('${tmp.path}/a$i'), Directory('${tmp.path}/b$i')]) {
        d.deleteSync(recursive: true);
      }
    },
  );
}
