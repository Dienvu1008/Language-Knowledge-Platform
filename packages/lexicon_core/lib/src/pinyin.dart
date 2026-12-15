/// Pinyin helpers (chinese-language D2, D3).
///
/// CC-CEDICT writes pinyin with tone numbers, one syllable per word
/// (`Bei3 jing1`, `lu:4`, `nu:3 er2`, `ma5`); dictionaries show tone marks
/// (`Běijīng`, `lǜ`, `nǚ'ér`, `ma`).
library;

const _marks = {
  'a': ['ā', 'á', 'ǎ', 'à'],
  'e': ['ē', 'é', 'ě', 'è'],
  'i': ['ī', 'í', 'ǐ', 'ì'],
  'o': ['ō', 'ó', 'ǒ', 'ò'],
  'u': ['ū', 'ú', 'ǔ', 'ù'],
  'ü': ['ǖ', 'ǘ', 'ǚ', 'ǜ'],
  'A': ['Ā', 'Á', 'Ǎ', 'À'],
  'E': ['Ē', 'É', 'Ě', 'È'],
  'I': ['Ī', 'Í', 'Ǐ', 'Ì'],
  'O': ['Ō', 'Ó', 'Ǒ', 'Ò'],
  'U': ['Ū', 'Ú', 'Ǔ', 'Ù'],
  'Ü': ['Ǖ', 'Ǘ', 'Ǚ', 'Ǜ'],
};

/// Combining marks for syllables without a vowel (`m2`, `n3`, `ng4`).
const _combining = ['\u0304', '\u0301', '\u030C', '\u0300'];

final Map<String, String> _unmarked = {
  for (final e in _marks.entries)
    for (final m in e.value) m: e.key,
};

final RegExp _syllable = RegExp(r'^([A-Za-zÜü:]+)([1-5])?$');

/// One syllable with a tone number (`hao3`, `lu:4`, `Bei3`, `r5`) with its
/// tone mark (`hǎo`, `lǜ`, `Běi`, `r`). `u:` and `v` are `ü`. The mark goes
/// on `a` or `e`, else on the `o` of `ou`, else on the last vowel; a
/// syllable without a vowel (`m2`, `ng4`) takes a combining mark on its
/// first letter. Tone 5 and no number mean the neutral tone (no mark).
/// Anything that is not a syllable is returned as it is.
String pinyinSyllableWithMark(String numbered) {
  final m = _syllable.firstMatch(numbered);
  if (m == null) return numbered;
  var letters = m.group(1)!
      .replaceAll('u:', 'ü')
      .replaceAll('U:', 'Ü')
      .replaceAll('v', 'ü')
      .replaceAll('V', 'Ü');
  if (letters.contains(':')) return numbered;
  final tone = int.tryParse(m.group(2) ?? '5') ?? 5;
  if (tone == 5) return letters;
  int at = -1;
  final lower = letters.toLowerCase();
  if (lower.contains('a')) {
    at = lower.indexOf('a');
  } else if (lower.contains('e')) {
    at = lower.indexOf('e');
  } else if (lower.contains('ou')) {
    at = lower.indexOf('o');
  } else {
    for (var i = letters.length - 1; i >= 0; i--) {
      if ('aeiouü'.contains(lower[i])) {
        at = i;
        break;
      }
    }
  }
  if (at < 0) {
    // Syllabic m or n.
    return letters[0] + _combining[tone - 1] + letters.substring(1);
  }
  final v = letters[at];
  final marked = _marks[v]![tone - 1];
  letters = letters.substring(0, at) + marked + letters.substring(at + 1);
  return letters;
}

/// A CC-CEDICT pinyin string (`Xi1 an1`, `nu:3 er2`, `Mai4 ke4 er3 · Jie2`)
/// as one word with tone marks (`Xī'ān`, `nǚ'ér`, `Màikè'ěr·Jié`): the
/// syllables are joined, with an apostrophe before a syllable that starts
/// with a, e or o. Tokens that are not syllables (`·`, `,`) are kept, and
/// a comma keeps a space after it.
String pinyinWithToneMarks(String numbered) {
  final out = StringBuffer();
  var previousWasSyllable = false;
  for (final token in numbered.trim().split(RegExp(r'\s+'))) {
    if (token.isEmpty) continue;
    final isSyllable = _syllable.hasMatch(token);
    final marked = pinyinSyllableWithMark(token);
    if (isSyllable) {
      final first = _unmarked[marked[0]] ?? marked[0];
      if (previousWasSyllable && 'aeoAEO'.contains(first)) out.write("'");
      out.write(marked);
    } else {
      out.write(token == ',' ? ', ' : token);
    }
    previousWasSyllable = isSyllable;
  }
  return out.toString().trim();
}

/// [pinyin] without tone marks (`nǚ'ér` → `nü'er`, `ḿ` → `m`); `ü` stays.
String pinyinWithoutTones(String pinyin) {
  final out = StringBuffer();
  for (final rune in pinyin.runes) {
    final c = String.fromCharCode(rune);
    if (rune >= 0x0300 && rune <= 0x036F && rune != 0x0308) continue;
    out.write(_unmarked[c] ?? c);
  }
  return out.toString();
}

/// The key under which two spellings of the same pinyin are equal (D2):
/// lowercase, no tones, no spaces, apostrophes, hyphens or middle dots,
/// `u:` and `v` as `ü`. Accepts tone numbers and tone marks alike.
String pinyinKey(String pinyin) {
  final marked = RegExp(r'[1-5]').hasMatch(pinyin)
      ? pinyinWithToneMarks(pinyin)
      : pinyin;
  return pinyinWithoutTones(marked)
      .toLowerCase()
      .replaceAll('u:', 'ü')
      .replaceAll('v', 'ü')
      .replaceAll(RegExp(r"[\s'’\-·,]"), '');
}
