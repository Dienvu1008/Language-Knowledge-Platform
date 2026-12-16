import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

/// Chinese merge key (chinese-language D2): the same Simplified lemma and
/// pinyin without tones are one Word across the Wiktionaries and CC-CEDICT.
const _license = SourceLicenseEntry(licenseId: 'CC0-1.0', attributionText: 't');
final _manifest =
    SourceLicenseManifest(const {'wikt': _license, 'cedict': _license});

final class _Stub implements ImportAdapter {
  _Stub(this.sourceName, this.records);
  @override
  final String sourceName;
  final List<RawRecord> records;
  @override
  Stream<RawRecord> read(SourceConfig config) => Stream.fromIterable(records);
}

final _zh = LanguageCode('zh');

List<RawRecord> _entry(String key, String lemma, String pos, String? pinyin,
        List<String> glosses) =>
    [
      RawRecord(
        entityType: EntityTypes.lexeme,
        sourceRecordKey: key,
        languageCode: _zh,
        fields: {
          'lemma': lemma,
          'partOfSpeech': pos,
          if (pinyin != null) 'pinyin': pinyin,
          if (pinyin != null)
            'forms': [
              [pinyin, 'romanization'],
            ],
        },
      ),
      for (final (i, g) in glosses.indexed)
        RawRecord(
          entityType: EntityTypes.wordSense,
          sourceRecordKey: '$key#s$i',
          languageCode: _zh,
          fields: {
            'lexemeKey': key,
            'definitionText': g,
            'definitionLanguageCode': 'en',
            'senseOrder': i,
          },
        ),
    ];

SourceConfig _config(String name) => SourceConfig(
      sourceName: name,
      datasetVersion: 'd1',
      languageCode: _zh,
      importTimestamp: DateTime.utc(2026, 1, 1),
    );

void main() {
  late Directory tmp;
  late Database db;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_zh_merge_');
    final wikt = [
      ..._entry('zh/學習/verb', '学习', 'verb', 'xuéxí', ['to study']),
      ..._entry('zh/行/character', '行', 'character', 'xíng', ['to walk']),
      ..._entry('zh/行/character~2', '行', 'character', 'háng', ['row']),
      // No pinyin (a Wu reading): 行 has two Words, so it stays alone;
      // 學習 has one, so it joins it.
      ..._entry('zh/行/character~3', '行', 'character', null, ['to endure']),
      ..._entry('zh/學習/noun', '学习', 'noun', null, ['an official trainee']),
    ];
    final cedict = [
      ..._entry('zh/学习/xue2_xi2', '学习', unknownPartOfSpeech, 'xuéxí',
          ['to learn']),
      ..._entry('zh/行/xing2', '行', unknownPartOfSpeech, 'xíng', ['OK']),
      ..._entry('zh/中/zhong1', '中', unknownPartOfSpeech, 'zhōng', ['middle']),
    ];
    final r = await StreamingImportPipeline(
      licenseManifest: _manifest,
      publishConfig: PublishConfig(
        outputDirectory: Directory('${tmp.path}/out'),
        version: 'v1',
        publishedAt: DateTime.utc(2026, 1, 2),
      ),
      mergeLexemes: true,
    ).run(
      // CC-CEDICT first, so that the known part of speech must still win.
      adapters: [_Stub('cedict', cedict), _Stub('wikt', wikt)],
      configs: {'cedict': _config('cedict'), 'wikt': _config('wikt')},
    );
    db = sqlite3.open(r.published.databaseFile.path, mode: OpenMode.readOnly);
  });
  tearDownAll(() {
    db.dispose();
    tmp.deleteSync(recursive: true);
  });

  List<String> senses(String id) => [
        for (final r in db.select(
            'SELECT definition_text FROM word_sense WHERE lexeme_id = ? '
            'ORDER BY sense_order',
            [id]))
          r.columnAt(0) as String,
      ];

  test('the same lemma and pinyin are one Word with every sense', () {
    final id = mergedChineseLexemeId('学习', 'xuéxí').value;
    final row = db.select(
        'SELECT lemma, part_of_speech FROM lexeme WHERE stable_id = ?', [id]);
    expect(row.single.columnAt(0), '学习');
    expect(row.single.columnAt(1), 'verb', reason: 'a known part of speech wins');
    // Sources in config order, each in dump order (trial 1: 中国 had the
    // Chūgoku region of a later entry first).
    expect(senses(id), ['to learn', 'to study', 'an official trainee']);
  });

  test('homographs with different pinyin stay apart; one without pinyin '
      'joins only an unambiguous Word', () {
    final xing = mergedChineseLexemeId('行', 'xing2').value;
    final hang = mergedChineseLexemeId('行', 'háng').value;
    expect(senses(xing), unorderedEquals(['to walk', 'OK']));
    expect(senses(hang), ['row']);
    final lemmas = db.select("SELECT stable_id, part_of_speech FROM lexeme "
        "WHERE lemma = '行' ORDER BY stable_id");
    expect(lemmas, hasLength(3), reason: 'xíng, háng and the Wu reading');
    final alone = mergedChineseLexemeId('行', null).value;
    expect(senses(alone), ['to endure']);
    // CC-CEDICT only: no part of speech is known.
    final zhong = mergedChineseLexemeId('中', 'zhong1').value;
    expect(
        db.select('SELECT part_of_speech FROM lexeme WHERE stable_id = ?',
            [zhong]).single.columnAt(0),
        unknownPartOfSpeech);
  });
}
