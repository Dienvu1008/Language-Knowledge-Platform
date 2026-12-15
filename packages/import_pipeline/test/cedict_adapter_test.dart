import 'dart:io';

import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';

/// CC-CEDICT reader and adapter (chinese-language task 2.2).
void main() {
  test('a line is parsed into its four parts', () {
    expect(parseCedictLine('學習 学习 [xue2 xi2] /to learn/to study/'),
        const CedictEntry('學習', '学习', 'xue2 xi2', ['to learn', 'to study']));
    expect(parseCedictLine('# CC-CEDICT'), isNull);
    expect(parseCedictLine(''), isNull);
    expect(() => parseCedictLine('學習 学习 xue2 xi2 /to learn/'),
        throwsFormatException);
    expect(() => parseCedictLine('學習 学习 [xue2 xi2] //'),
        throwsFormatException);
  });

  test('an entry becomes a Simplified lexeme with forms and senses', () {
    final rs = CedictAdapter().mapEntry(
        const CedictEntry('學習', '学习', 'xue2 xi2', ['to learn', 'to study']));
    final lexeme = rs.first;
    expect(lexeme.entityType, EntityTypes.lexeme);
    expect(lexeme.fields['lemma'], '学习');
    expect(lexeme.fields['partOfSpeech'], unknownPartOfSpeech);
    expect(lexeme.fields['pinyin'], 'xuéxí');
    expect(lexeme.fields['forms'], [
      ['學習', 'traditional'],
      ['xuéxí', 'romanization'],
    ]);
    expect([for (final r in rs.skip(1)) r.fields['definitionText']],
        ['to learn', 'to study']);
    expect(rs.skip(1).every((r) => r.fields['definitionLanguageCode'] == 'en'),
        isTrue);
    // Same spelling in both scripts: no traditional form; no proper-noun
    // flag (a surname line merges with the common word).
    final name = CedictAdapter()
        .mapEntry(const CedictEntry('北京', '北京', 'Bei3 jing1', ['Beijing']))
        .first;
    expect(name.fields['forms'], [
      ['Běijīng', 'romanization'],
    ]);
    expect(name.fields.containsKey('properNoun'), isFalse);
  });

  test('the file is read, malformed lines are counted and skipped', () async {
    final dir = Directory.systemTemp.createTempSync('lkp_cedict_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File('${dir.path}/c.txt')
      ..writeAsStringSync('# comment\n'
          '行 行 [xing2] /to walk/OK/\n'
          '行 行 [hang2] /row/line/\n'
          'broken line\n'
          '行 行 [xing2] /capable/\n');
    final a = CedictAdapter();
    final rs = await a
        .read(SourceConfig(
            sourceName: 'cedict',
            datasetVersion: 'cedict-test',
            languageCode: LanguageCode('zh'),
            importTimestamp: DateTime.utc(2026, 12, 14),
            inputPath: f.path))
        .toList();
    expect(a.malformedLines, 1);
    expect(
        [for (final r in rs) if (r.entityType == EntityTypes.lexeme) r.sourceRecordKey],
        ['zh/行/xing2', 'zh/行/hang2', 'zh/行/xing2~2']);
  });

  // Feature: chinese-language, Property ZH3: CEDICT reader
  // **Validates: Requirements 1.1**
  const hanzi = ['学', '習', '习', '行', '好', '中', '國', '国', '人', '女'];
  const syllables = ['xue2', 'xi2', 'xing2', 'hao3', 'zhong1', 'guo2', 'ren2',
    'nu:3', 'ma5', 'Bei3'];
  const words = ['to learn', 'study', 'row', 'good', 'CL:個|个[ge4]', 'China',
    'person', 'variant of 學|学[xue2]', 'woman', '(literary) old'];
  Glados(any.intInRange(0, 1 << 30), ExploreConfig(numRuns: 200))
      .test('written entries read back the same', (seed) {
    final r = Random(seed);
    String pick(List<String> xs, int n) =>
        [for (var i = 0; i < n; i++) xs[r.nextInt(xs.length)]].join('');
    final n = 1 + r.nextInt(4);
    final e = CedictEntry(
      pick(hanzi, n),
      pick(hanzi, n),
      [for (var i = 0; i < n; i++) syllables[r.nextInt(syllables.length)]]
          .join(' '),
      [for (var i = 0, c = 1 + r.nextInt(3); i < c; i++) words[r.nextInt(words.length)]],
    );
    expect(parseCedictLine(e.toString()), e);
  });
}
