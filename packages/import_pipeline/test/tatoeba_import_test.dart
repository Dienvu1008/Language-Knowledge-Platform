import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:test/test.dart';

import 'support/tatoeba_support.dart';

/// Fixture import of Tatoeba pairs with a stub dictionary (PM-1 Requirement
/// 7.1), through the streaming and the in-memory pipeline.
void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('lkp_tatoeba_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  const sentences = <Row>[
    (1, 'eng', 'I look up the word.', 'alice'),
    (2, 'vie', 'Tôi tra từ đó.', 'binh'),
    (3, 'eng', 'The house is big.', r'\N'),
    (4, 'vie', 'Nhà to.', 'binh'),
    (5, 'eng', 'Unrelated words only.', 'carol'),
    (6, 'vie', 'Không có gì.', 'binh'),
    (7, 'eng', 'My bicycle is red.', 'dave'),
    (8, 'vie', 'Xe đạp của tôi màu đỏ.', 'binh'),
    (9, 'eng', 'Not in any pair.', 'erin'),
    (10, 'fra', 'Une maison.', 'fred'),
  ];
  const links = [(1, 2), (3, 4), (5, 6), (7, 8), (3, 10)];

  test('streaming: links, translations, licenses, drops and manifest',
      () async {
    final adapter = writeTatoeba(Directory('${tmp.path}/t'), sentences, links,
        cc0: {3});
    final result = await runStreaming('${tmp.path}/out', adapter);
    expect(result.rejections, isEmpty);
    final p = result.published;
    final db = openRelease(p);
    addTearDown(db.dispose);

    // "look up" is one expression; "I" is exact; "US" must not match "us".
    expect(linksOf(db), [
      'I look up the word. -> I/pronoun #1',
      'I look up the word. -> look up/verb #1',
      'My bicycle is red. -> bicycle/noun #1',
      'Nhà to. -> nhà/noun #1',
      'The house is big. -> house/noun #1',
      'Tôi tra từ đó. -> tôi/pronoun #1',
      'Xe đạp của tôi màu đỏ. -> tôi/pronoun #2',
      'Xe đạp của tôi màu đỏ. -> xe đạp/noun #1',
    ]);
    expect(translationsOf(db), [
      'I look up the word. => Tôi tra từ đó.',
      'My bicycle is red. => Xe đạp của tôi màu đỏ.',
      'Nhà to. => The house is big.',
      'The house is big. => Nhà to.',
      'Tôi tra từ đó. => I look up the word.',
      'Xe đạp của tôi màu đỏ. => My bicycle is red.',
    ]);

    // Per-sentence license and attribution.
    final credits = {
      for (final r in db.select(
          'SELECT e.sentence_text, s.license_id, s.attribution_text '
          'FROM example_sentence e JOIN source_record s '
          'ON s.id = e.source_record_id'))
        r.columnAt(0) as String: '${r.columnAt(1)} | ${r.columnAt(2)}',
    };
    expect(credits['I look up the word.'],
        'CC-BY-2.0-FR | Tatoeba sentence #1 by alice '
        '(https://tatoeba.org/sentences/show/1), CC BY 2.0 FR.');
    expect(credits['The house is big.'],
        'CC0-1.0 | Tatoeba sentence #3 (https://tatoeba.org/sentences/show/3), '
        'CC0 1.0.');

    // The pair 5/6 matched no lemma and was dropped with its source records.
    expect(credits.containsKey('Unrelated words only.'), isFalse);
    expect(credits.containsKey('Không có gì.'), isFalse);
    expect(credits.containsKey('Not in any pair.'), isFalse);
    expect(credits.containsKey('Une maison.'), isFalse);
    final orphanSources = db.select(
        "SELECT count(*) FROM source_record WHERE source_name = 'tatoeba' AND "
        'id NOT IN (SELECT source_record_id FROM example_sentence)');
    expect(orphanSources.first.columnAt(0), 0);

    final counts = p.manifest['counts'] as Map;
    expect(p.manifest['formatVersion'], greaterThanOrEqualTo(2));
    expect(p.manifest['schemaVersion'], 1);
    expect(counts['exampleSentence'], 6);
    expect(counts['exampleLink'], 8);
    expect(counts['exampleTranslation'], 6);
    expect(counts['corpusSentencesDropped'], 2);
  });

  test('the in-memory pipeline gives the same links and translations',
      () async {
    final dir = Directory('${tmp.path}/t');
    final streaming = await runStreaming(
        '${tmp.path}/s', writeTatoeba(dir, sentences, links, cc0: {3}),
        merge: false);
    final memory = await runInMemory(
        '${tmp.path}/m', writeTatoeba(dir, sentences, links, cc0: {3}));
    final a = openRelease(streaming.published);
    final b = openRelease(memory);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    expect(linksOf(b), linksOf(a));
    expect(translationsOf(b), translationsOf(a));
    expect(memory.manifest['formatVersion'], greaterThanOrEqualTo(2));
    expect((memory.manifest['counts'] as Map)['corpusSentencesDropped'], 2);
  });

  test('a Tatoeba source without license documentation is rejected', () async {
    final adapter = writeTatoeba(Directory('${tmp.path}/t'), sentences, links);
    final result = await StreamingImportPipeline(
      licenseManifest: SourceLicenseManifest(const {
        'dict': dictLicense,
        'tatoeba': SourceLicenseEntry(licenseId: 'CC-BY-2.0-FR'),
      }),
      publishConfig: PublishConfig(
        outputDirectory: Directory('${tmp.path}/out'),
        version: 'v1',
        publishedAt: DateTime.utc(2026, 12, 6),
      ),
    ).run(
      adapters: [StubAdapter('dict', dictionary()), adapter],
      configs: {
        'dict': configFor('dict', 'en'),
        'tatoeba': configFor('tatoeba', 'en'),
      },
    );
    expect(result.rejections.single.sourceName, 'tatoeba');
    final db = openRelease(result.published);
    addTearDown(db.dispose);
    expect(db.select('SELECT count(*) FROM example_sentence').first.columnAt(0),
        0);
  });

  test('a Kaikki-only build has empty new tables and formatVersion >= 2',
      () async {
    final result = await StreamingImportPipeline(
      licenseManifest: manifest,
      publishConfig: PublishConfig(
        outputDirectory: Directory('${tmp.path}/out'),
        version: 'v1',
        publishedAt: DateTime.utc(2026, 12, 6),
      ),
    ).run(
      adapters: [StubAdapter('dict', dictionary())],
      configs: {'dict': configFor('dict', 'en')},
    );
    final db = openRelease(result.published);
    addTearDown(db.dispose);
    expect(db.select('SELECT count(*) FROM example_link').first.columnAt(0), 0);
    expect(db.select('PRAGMA user_version').first.columnAt(0), 1);
    expect(result.published.manifest['formatVersion'], greaterThanOrEqualTo(2));
  });

  test('a sentence translation pointing at a missing sentence is excluded',
      () async {
    final result = await StreamingImportPipeline(
      licenseManifest: manifest,
      publishConfig: PublishConfig(
        outputDirectory: Directory('${tmp.path}/out'),
        version: 'v1',
        publishedAt: DateTime.utc(2026, 12, 6),
      ),
    ).run(
      adapters: [
        StubAdapter('dict', dictionary()),
        StubAdapter('tatoeba', [
          const RawRecord(
              entityType: EntityTypes.sentenceTranslation,
              sourceRecordKey: 't/1/2',
              fields: {'fromSentenceKey': 's/1', 'toSentenceKey': 's/2'}),
        ]),
      ],
      configs: {
        'dict': configFor('dict', 'en'),
        'tatoeba': configFor('tatoeba', 'en'),
      },
    );
    expect(result.excludedCount, 1);
    expect(result.validationSample.single.violatedConstraint,
        contains('references unknown or excluded corpusSentence'));
  });
}
