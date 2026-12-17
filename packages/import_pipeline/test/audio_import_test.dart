import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

/// Commons recordings of an entry (pm-2-audio task 2.1, D4): kept in the
/// release metadata (`lexeme_audio`) with their region, not in the
/// dictionary tables.
Map<String, Object?> _house({String word = 'house'}) => {
      'word': word,
      'pos': 'noun',
      'lang_code': 'en',
      'sounds': [
        {'ipa': '/haʊs/', 'tags': ['US']},
        {'audio': 'En-us-house.ogg', 'tags': ['US'],
          'mp3_url': 'https://upload.wikimedia.org/x/En-us-house.ogg.mp3'},
        {'audio': 'En-uk-house.ogg', 'tags': ['Received-Pronunciation']},
        {'audio': 'En-us-house.ogg', 'tags': ['US']},
      ],
      'senses': [
        {'glosses': ['A building']},
      ],
    };

void main() {
  test('the adapter keeps each recording once, in entry order, with region',
      () {
    final rs = KaikkiAdapter(entryLanguages: {'en'}).mapEntry(_house());
    final lexeme = rs.first;
    expect(lexeme.fields['audio'], [
      ['En-us-house.ogg', 'US'],
      ['En-uk-house.ogg', 'UK'],
    ]);
    // The dictionary's pronunciations are unchanged: IPA only.
    final p = [
      for (final r in rs)
        if (r.entityType == EntityTypes.pronunciation) r.fields,
    ];
    expect(p, hasLength(1));
    expect(p.single.containsKey('audioAssetReference'), isFalse);
  });

  test('Chinese keeps Mandarin recordings only', () {
    final rs = KaikkiAdapter(entryLanguages: {'zh'}).mapEntry({
      'word': '學習',
      'pos': 'verb',
      'lang_code': 'zh',
      'forms': [
        {'form': '学习', 'tags': ['Simplified-Chinese']},
      ],
      'sounds': [
        {'audio': 'Zh-xuéxí.ogg', 'tags': ['Mandarin']},
        {'audio': 'Yue-hok6zaap6.ogg', 'tags': ['Cantonese']},
      ],
      'senses': [
        {'glosses': ['to study']},
      ],
    });
    expect(rs.first.fields['audio'], [
      ['Zh-xuéxí.ogg', ''],
    ]);
  });

  test('recordings are left out of the content fingerprint', () {
    expect(derivedFields, contains('audio'));
  });

  test('the release metadata lists the recordings of each published lexeme',
      () async {
    final tmp = Directory.systemTemp.createTempSync('lkp_audio_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final dump = File('${tmp.path}/d.jsonl')
      ..writeAsStringSync([
        '{"word":"house","pos":"noun","lang_code":"en","sounds":['
            '{"audio":"En-us-house.ogg","tags":["US"]},'
            '{"audio":"En-uk-house.ogg","tags":["UK"]}],'
            '"senses":[{"glosses":["A building"]}]}',
        '{"word":"water","pos":"noun","lang_code":"en",'
            '"senses":[{"glosses":["A liquid"]}]}',
      ].join('\n'));
    final r = await StreamingImportPipeline(
      licenseManifest: kaikkiLicenseManifest,
      publishConfig: PublishConfig(
          outputDirectory: Directory('${tmp.path}/out'),
          version: 'v1',
          publishedAt: DateTime.utc(2026, 12, 17)),
      mergeLexemes: true,
    ).run(adapters: [
      KaikkiAdapter(entryLanguages: {'en'}),
    ], configs: {
      kaikkiSourceName: SourceConfig(
          sourceName: kaikkiSourceName,
          datasetVersion: 'd1',
          languageCode: LanguageCode('en'),
          importTimestamp: DateTime.utc(2026, 12, 17),
          inputPath: dump.path),
    });
    final meta = sqlite3.open(
        '${r.published.databaseFile.parent.path}/$releaseMetadataFileName',
        mode: OpenMode.readOnly);
    final release = sqlite3.open(r.published.databaseFile.path,
        mode: OpenMode.readOnly);
    addTearDown(() {
      meta.dispose();
      release.dispose();
    });
    final house = release
        .select("SELECT stable_id FROM lexeme WHERE lemma = 'house'")
        .single
        .columnAt(0);
    expect([
      for (final row in meta.select(
          'SELECT lexeme_id, file, region, rank FROM lexeme_audio '
          'ORDER BY lexeme_id, rank'))
        [row.columnAt(0), row.columnAt(1), row.columnAt(2), row.columnAt(3)],
    ], [
      [house, 'En-us-house.ogg', 'US', 0],
      [house, 'En-uk-house.ogg', 'UK', 1],
    ]);
    expect(
        release.select('SELECT count(*) FROM pronunciation '
            'WHERE audio_asset_ref IS NOT NULL').single.columnAt(0),
        0);
  });
}
