import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';

/// Pinyin conversion (chinese-language task 1.2).
void main() {
  test('syllables get their tone mark by the placement rule', () {
    expect(pinyinSyllableWithMark('hao3'), 'hǎo');
    expect(pinyinSyllableWithMark('lu:4'), 'lǜ');
    expect(pinyinSyllableWithMark('nv3'), 'nǚ');
    expect(pinyinSyllableWithMark('dou1'), 'dōu');
    expect(pinyinSyllableWithMark('gui4'), 'guì');
    expect(pinyinSyllableWithMark('liu2'), 'liú');
    expect(pinyinSyllableWithMark('xue2'), 'xué');
    expect(pinyinSyllableWithMark('Bei3'), 'Běi');
    expect(pinyinSyllableWithMark('ma5'), 'ma');
    expect(pinyinSyllableWithMark('ma'), 'ma');
    expect(pinyinSyllableWithMark('m2'), 'm\u0301');
    expect(pinyinSyllableWithMark('·'), '·');
  });

  test('words are joined, with apostrophes before a, e and o', () {
    expect(pinyinWithToneMarks('Bei3 jing1'), 'Běijīng');
    expect(pinyinWithToneMarks('Xi1 an1'), "Xī'ān");
    expect(pinyinWithToneMarks('nu:3 er2'), "nǚ'ér");
    expect(pinyinWithToneMarks('hua4 r5'), 'huàr');
    expect(pinyinWithToneMarks('Mai4 ke4 er3 · Jie2 ke4 xun4'),
        "Màikè'ěr·Jiékèxùn");
    expect(pinyinWithToneMarks('yi1 , er4'), 'yī, èr');
  });

  test('keys ignore tones, case and separators', () {
    expect(pinyinKey("Xī'ān"), 'xian');
    expect(pinyinKey('Xi1 an1'), 'xian');
    expect(pinyinKey('nu:3 er2'), 'nüer');
    expect(pinyinKey("nǚ'ér"), 'nüer');
    expect(pinyinKey('xíng'), isNot(pinyinKey('háng')));
  });

  // Feature: chinese-language, Property ZH2: Pinyin
  // **Validates: Requirements 1.4**
  const initials = ['', 'b', 'p', 'm', 'f', 'd', 't', 'n', 'l', 'g', 'k', 'h',
    'j', 'q', 'x', 'zh', 'ch', 'sh', 'r', 'z', 'c', 's', 'y', 'w'];
  const finals = ['a', 'o', 'e', 'ai', 'ei', 'ao', 'ou', 'an', 'en', 'ang',
    'eng', 'ong', 'i', 'ia', 'ie', 'iao', 'iu', 'ian', 'in', 'iang', 'ing',
    'iong', 'u', 'ua', 'uo', 'uai', 'ui', 'uan', 'un', 'uang', 'u:', 'u:e',
    'er'];
  Glados3(any.intInRange(0, initials.length), any.intInRange(0, finals.length),
          any.intInRange(1, 6), ExploreConfig(numRuns: 300))
      .test('one mark, on the right vowel, and removable', (i, f, tone) {
    final plain = '${initials[i]}${finals[f]}';
    final marked = pinyinSyllableWithMark('$plain$tone');
    final base = plain.replaceAll('u:', 'ü');
    expect(pinyinWithoutTones(marked), base);
    final markedCount = marked.runes
        .where((r) => pinyinWithoutTones(String.fromCharCode(r)) !=
            String.fromCharCode(r))
        .length;
    expect(markedCount, tone == 5 ? 0 : 1);
    if (tone != 5) {
      final at = [
        for (var k = 0; k < marked.length; k++)
          if (pinyinWithoutTones(marked[k]) != marked[k]) k,
      ].single;
      final expected = base.contains('a')
          ? base.indexOf('a')
          : base.contains('e')
              ? base.indexOf('e')
              : base.contains('ou')
                  ? base.indexOf('o')
                  : base.lastIndexOf(RegExp('[iouü]'));
      expect(at, expected, reason: '$plain$tone → $marked');
    }
  });
}
