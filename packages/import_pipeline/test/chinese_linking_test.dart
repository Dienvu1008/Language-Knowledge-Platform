import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

import 'support/tatoeba_support.dart';

/// Chinese corpus sentences are segmented before linking (chinese-language
/// task 3.2, D7).
RawRecord _zh(String lemma, {String? traditional}) => RawRecord(
      entityType: EntityTypes.lexeme,
      sourceRecordKey: 'zh/$lemma',
      languageCode: LanguageCode('zh'),
      fields: {
        'lemma': lemma,
        'partOfSpeech': 'noun',
        if (traditional != null)
          'forms': [
            [traditional, 'traditional'],
          ],
      },
    );

void main() {
  test('sentences link to the Words of the most probable segmentation, '
      'Traditional ones through their form', () async {
    final tmp = Directory.systemTemp.createTempSync('lkp_zh_link_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final t = writeTatoeba(Directory('${tmp.path}/t'), [
      (1, 'cmn', '研究生命起源。', 'u1'),
      (2, 'eng', 'Study the origin of life.', 'u2'),
      (3, 'cmn', '我在學習。', 'u3'),
      (4, 'eng', 'I am studying.', 'u4'),
    ], [
      (1, 2),
      (3, 4),
    ]);
    final tatoeba = TatoebaAdapter(
        sentenceFiles: t.sentenceFiles,
        linkFiles: t.linkFiles,
        cc0Files: t.cc0Files,
        languages: const {'eng': 'en', 'cmn': 'zh'});
    final dict = [
      _zh('研究'), _zh('研究生'), _zh('生命'), _zh('命'), _zh('起源'),
      _zh('我'), _zh('在'), _zh('学习', traditional: '學習'),
      lexeme('en', 'study', pos: 'verb'),
    ];
    final r = await StreamingImportPipeline(
      licenseManifest: manifest,
      publishConfig: PublishConfig(
        outputDirectory: Directory('${tmp.path}/out'),
        version: 'v1',
        publishedAt: DateTime.utc(2026, 12, 16),
        segmentation: const {
          'zh': {
            '研究': 5.3, '研究生': 4.2, '生命': 5.0, '命': 4.6, '起源': 4.4,
            '我': 7.0, '在': 6.9, '学习': 5.5,
          },
        },
      ),
      mergeLexemes: true,
    ).run(
      adapters: [StubAdapter('dict', dict), tatoeba],
      configs: {
        'dict': configFor('dict', 'zh'),
        'tatoeba': configFor('tatoeba', 'en'),
      },
    );
    final db = openRelease(r.published);
    addTearDown(db.dispose);
    final links = linksOf(db);
    expect(links, containsAll([
      '研究生命起源。 -> 研究/noun #1',
      '研究生命起源。 -> 生命/noun #1',
      '研究生命起源。 -> 起源/noun #1',
      '我在學習。 -> 学习/noun #1',
    ]));
    expect(links.where((l) => l.contains('研究生/') || l.contains('-> 命/')),
        isEmpty);
  });
}
