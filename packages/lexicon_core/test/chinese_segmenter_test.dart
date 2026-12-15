import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';

/// Chinese segmentation (chinese-language task 3.1).
void main() {
  // Zipf values roughly as in wordfreq.
  const zipfs = {
    '研究': 5.3, '研究生': 4.2, '生命': 5.0, '命': 4.6, '起源': 4.4,
    '我们': 6.4, '在': 6.9, '北京': 5.5, '北京大学': 4.3, '大学': 5.3,
    '学习': 5.5, '学': 5.2, '习': 3.6, '生': 5.1, '研': 3.5, '究': 3.4,
  };
  final segmenter = ChineseSegmenter(
      isWord: zipfs.containsKey, zipf: (w) => zipfs[w]);

  test('the most probable path, not the longest match', () {
    expect(segmenter.split('研究生命起源'), ['研究', '生命', '起源']);
    expect(segmenter.split('我们在北京大学学习'),
        ['我们', '在', '北京大学', '学习']);
  });

  test('unknown characters and other scripts become single tokens', () {
    expect(segmenter.split('我们OK'), ['我们', 'O', 'K']);
    expect(segmenter.split('𠀀学习'), ['𠀀', '学习'], reason: 'Extension B');
    expect(segmenter.split(''), isEmpty);
    final spans = segmenter.segment('𠀀学习');
    expect(spans.first, (start: 0, end: 2));
  });

  test('the strategy segments Han runs and keeps other words whole', () {
    final tokens = ChineseStrategy(segmenter).tokenize('我们在北京大学学习，OK吗？3D打印');
    expect([for (final t in tokens) t.text],
        ['我们', '在', '北京大学', '学习', 'OK', '吗', '3D', '打', '印']);
    for (final t in tokens) {
      expect('我们在北京大学学习，OK吗？3D打印'.substring(t.start, t.end), t.text);
    }
  });

  test('a Word without frequency gets the default', () {
    final s = ChineseSegmenter(isWord: {'词典', '典'}.contains);
    expect(s.split('词典'), ['词典']);
  });

  // Feature: chinese-language, Property ZH1: Segmentation
  // **Validates: Requirements 3.1, 3.2, 6.1**
  const alphabet = ['甲', '乙', '丙', '丁', '戊'];
  Glados(any.intInRange(0, 1 << 30), ExploreConfig(numRuns: 300))
      .test('rebuilds the text, uses Words, is the best and deterministic',
          (seed) {
    final r = Random(seed);
    final words = <String, double>{};
    for (var i = 0, c = r.nextInt(10); i < c; i++) {
      final len = 1 + r.nextInt(3);
      final w = [for (var k = 0; k < len; k++) alphabet[r.nextInt(5)]].join();
      words[w] = 1 + r.nextInt(60) / 10;
    }
    final text = [for (var k = 0, n = r.nextInt(8); k < n; k++)
      alphabet[r.nextInt(5)]].join();
    final s = ChineseSegmenter(
        isWord: words.containsKey, zipf: (w) => words[w], maxWordLength: 3);

    final tokens = s.split(text);
    expect(tokens.join(), text);
    for (final t in tokens) {
      if (t.length > 1) expect(words.containsKey(t), isTrue, reason: t);
    }
    expect(s.split(text), tokens);

    // Brute force: every split into Words and single characters.
    double? best;
    void walk(int i, List<String> acc) {
      if (i == text.length) {
        final sc = s.scoreOf(acc)!;
        if (best == null || sc > best!) best = sc;
        return;
      }
      for (var j = i + 1; j <= text.length && j - i <= 3; j++) {
        final w = text.substring(i, j);
        if (j - i > 1 && !words.containsKey(w)) continue;
        walk(j, [...acc, w]);
      }
    }

    walk(0, []);
    if (text.isNotEmpty) {
      expect(s.scoreOf(tokens)!, closeTo(best!, 1e-9));
    }
  });
}
