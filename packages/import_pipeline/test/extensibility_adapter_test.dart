// Extensibility: a new source and a new language are added with an
// ImportAdapter and data only (Requirements 20.1, 20.4, 20.5). The pipeline
// stages, their order and `lexicon_core` stay untouched.
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

/// A stub adapter for a made-up French/German word list.
class _StubWordListAdapter implements ImportAdapter {
  @override
  String get sourceName => 'stub-wordlist';

  @override
  Stream<RawRecord> read(SourceConfig config) async* {
    yield RawRecord(
      entityType: EntityTypes.lexeme,
      sourceRecordKey: 'fr/chat',
      languageCode: LanguageCode('fr'),
      fields: const {'lemma': 'chat', 'partOfSpeech': 'noun'},
    );
    yield RawRecord(
      entityType: EntityTypes.wordSense,
      sourceRecordKey: 'fr/chat/1',
      languageCode: LanguageCode('fr'),
      fields: const {
        'lexemeKey': 'fr/chat',
        'definitionText': 'a small domesticated feline',
        'definitionLanguageCode': 'en',
        'senseOrder': 0,
      },
    );
    yield RawRecord(
      entityType: EntityTypes.lexeme,
      sourceRecordKey: 'de/Haus',
      languageCode: LanguageCode('de'),
      fields: const {'lemma': 'Haus', 'partOfSpeech': 'noun'},
    );
    yield RawRecord(
      entityType: EntityTypes.wordSense,
      sourceRecordKey: 'de/Haus/1',
      languageCode: LanguageCode('de'),
      fields: const {
        'lexemeKey': 'de/Haus',
        'definitionText': 'a building for living in',
        'definitionLanguageCode': 'en',
        'senseOrder': 0,
      },
    );
  }
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('extensibility'));
  tearDown(() => tmp.deleteSync(recursive: true));

  const license = SourceLicenseEntry(
      licenseId: 'CC0-1.0', attributionText: 'Stub word list, CC0');

  SourceConfig config() => SourceConfig(
        sourceName: 'stub-wordlist',
        datasetVersion: '1',
        languageCode: LanguageCode('fr'),
        importTimestamp: DateTime.utc(2024, 1, 2),
      );

  test('a stub adapter plugs in with every stage unchanged (20.4, 20.5)',
      () async {
    PublishResult? published;
    final result = await ImportPipeline(
      licenseManifest:
          const SourceLicenseManifest({'stub-wordlist': license}),
      stages: standardStages(
        publish: publishStage(
          PublishConfig(
            outputDirectory: Directory('${tmp.path}/out'),
            version: '1',
            publishedAt: DateTime.utc(2024, 2, 1),
          ),
          onPublished: (p) => published = p,
        ),
      ),
    ).run(
      adapters: [_StubWordListAdapter()],
      configs: {'stub-wordlist': config()},
    );

    // Same seven stages in the same order as for any other adapter.
    expect(result.stagesRun, PipelineStage.ordered);
    expect(PipelineStage.ordered, [
      PipelineStage.source,
      PipelineStage.import,
      PipelineStage.normalize,
      PipelineStage.validate,
      PipelineStage.enrich,
      PipelineStage.qualityReview,
      PipelineStage.publish,
    ]);
    expect(result.rejections, isEmpty);
    expect(result.validationReport, isEmpty);
    expect(result.records, hasLength(4));
    for (final r in result.records) {
      expect(r.provenance.sourceName, 'stub-wordlist');
      expect(r.provenance.licenseId, 'CC0-1.0');
    }

    // The new languages arrive as data rows in the release.
    final db = sqlite.sqlite3.open(published!.databaseFile.path,
        mode: sqlite.OpenMode.readOnly);
    addTearDown(db.dispose);
    final rows = db
        .select('SELECT language_code, lemma FROM lexeme ORDER BY lemma')
        .map((r) => '${r['language_code']}:${r['lemma']}')
        .toList();
    expect(rows, ['de:Haus', 'fr:chat']);
    final codes = db
        .select('SELECT code FROM language ORDER BY code')
        .map((r) => r['code'])
        .toList();
    expect(codes, containsAll(['de', 'fr', 'en']));
  });

  test('the license gate applies to a new adapter like any other (20.4)',
      () async {
    final result = await ImportPipeline(
      licenseManifest: const SourceLicenseManifest({}),
    ).run(
      adapters: [_StubWordListAdapter()],
      configs: {'stub-wordlist': config()},
    );
    expect(result.records, isEmpty);
    expect(result.rejections.single.sourceName, 'stub-wordlist');
  });
}
