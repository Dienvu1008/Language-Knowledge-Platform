// Each property run builds one or two small releases on disk.
@Timeout(Duration(minutes: 10))
library;

import 'dart:io';

import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';

import 'support/tatoeba_support.dart';

/// Vocabulary for generated sentences: dictionary lemmas in several cases
/// plus words that match nothing.
const _enWords = [
  'I', 'i', 'look', 'Look', 'up', 'UP', 'house', 'House', 'bicycle', 'US',
  'us', 'the', 'red', 'big', 'zebra', //
];
const _viWords = ['xe', 'Xe', 'đạp', 'tôi', 'Tôi', 'nhà', 'to', 'màu', 'đỏ'];

/// Builds pairs from generated word index lists: sentence 2k+1 (English) and
/// 2k+2 (Vietnamese).
(List<Row>, List<(int, int)>) _corpus(List<List<int>> en, List<List<int>> vi) {
  final rows = <Row>[];
  final links = <(int, int)>[];
  final n = en.length < vi.length ? en.length : vi.length;
  for (var k = 0; k < n; k++) {
    final a = 2 * k + 1;
    final b = 2 * k + 2;
    String words(List<int> ix, List<String> v) =>
        ix.isEmpty ? 'zzz' : [for (final i in ix) v[i % v.length]].join(' ');
    rows
      ..add((a, 'eng', '${words(en[k], _enWords)}.', 'u$a'))
      ..add((b, 'vie', '${words(vi[k], _viWords)}.', 'u$b'));
    links.add((a, b));
  }
  return (rows, links);
}

/// Word index lists for up to 8 sentences, derived from one integer seed so
/// that Glados shrinks a scalar (each run builds releases; shrinking nested
/// lists would rebuild them thousands of times).
List<List<int>> _words(int seed) {
  final r = Random(seed);
  final sentences = r.nextInt(9);
  return [
    for (var s = 0; s < sentences; s++)
      List.generate(r.nextInt(26), (_) => r.nextInt(40)),
  ];
}

final _seed = any.intInRange(0, 1 << 30);

void main() {
  late Directory tmp;
  setUpAll(() => tmp = Directory.systemTemp.createTempSync('lkp_linker_'));
  tearDownAll(() => tmp.deleteSync(recursive: true));
  var run = 0;
  String dir() => '${tmp.path}/${run++}';

  // Feature: pm-1-tatoeba, Property T1: linking is independent of input order and batch size
  // **Validates: PM-1 Requirement 3.7**
  Glados(_seed, ExploreConfig(numRuns: 100))
      .test('same links for any line order and batch size', (seed) async {
    final (rows, links) = _corpus(_words(seed), _words(seed ~/ 3 + 7));
    final base = dir();
    final a = await runStreaming(
        '$base/a', writeTatoeba(Directory('$base/ta'), rows, links));
    final b = await runStreaming(
        '$base/b', writeTatoeba(Directory('$base/tb'), rows, links, seed: seed),
        batchSize: 1 + seed % 7);
    final da = openRelease(a.published);
    final db = openRelease(b.published);
    try {
      expect(linksOf(db), linksOf(da));
      expect(translationsOf(db), translationsOf(da));
      expect(b.published.manifest['counts'], a.published.manifest['counts']);
    } finally {
      da.dispose();
      db.dispose();
    }
  });

  // Feature: pm-1-tatoeba, Property T2: at most sentenceCap links per lexeme, the top ranked ones
  // Feature: pm-1-tatoeba, Property T5: release integrity after linking
  // **Validates: PM-1 Requirements 3.5, 3.6, 4.2, 5.6**
  Glados(_seed, ExploreConfig(numRuns: 100))
      .test('cap and integrity', (seed) async {
    final cap = 1 + seed % 3;
    // Every English sentence also contains "house" to stress the cap.
    final withHouse = [for (final s in _words(seed)) [...s, 6]];
    final (rows, links) = _corpus(withHouse, withHouse);
    final base = dir();
    final r = await runStreaming(
        '$base/o', writeTatoeba(Directory('$base/t'), rows, links),
        sentenceCap: cap);
    final db = openRelease(r.published);
    try {
      final perLexeme = db.select('SELECT lexeme_id, count(*) FROM '
          'example_link WHERE rank <= ? GROUP BY lexeme_id', [cap]);
      for (final row in perLexeme) {
        expect(row.columnAt(1) as int, lessThanOrEqualTo(cap));
      }
      // Links above the cap keep a translation of a capped sentence: one
      // link per such sentence (german-language task 5).
      final above = db.select('SELECT l.example_id, (SELECT count(*) FROM '
          'example_link o WHERE o.example_id = l.example_id), EXISTS (SELECT '
          '1 FROM example_translation t JOIN example_link k ON k.example_id = '
          't.translation_example_id AND k.rank <= ? WHERE t.example_id = '
          'l.example_id) FROM example_link l WHERE l.rank > ?', [cap, cap]);
      for (final row in above) {
        expect(row.columnAt(1), 1, reason: '${row.columnAt(0)}');
        expect(row.columnAt(2), 1, reason: '${row.columnAt(0)}');
      }
      // The kept "house" sentences are the best ranked by the rule.
      final english = [
        for (final s in rows)
          if (s.$2 == 'eng')
            (s.$1, const DefaultUnicodeStrategy().tokenize(s.$3).length),
      ]..sort((x, y) {
          int key(int t) => t >= 4 && t <= 20 ? 0 : 1;
          final c = key(x.$2).compareTo(key(y.$2));
          if (c != 0) return c;
          final d = x.$2.compareTo(y.$2);
          return d != 0 ? d : x.$1.compareTo(y.$1);
        });
      final expected = {for (final e in english.take(cap)) 's/${e.$1}'};
      final kept = db
          .select("SELECT e.sentence_text FROM example_link l "
              "JOIN example_sentence e ON e.stable_id = l.example_id "
              "JOIN lexeme x ON x.stable_id = l.lexeme_id "
              "WHERE x.lemma = 'house' AND x.language_code = 'en' "
              'AND l.rank <= $cap')
          .map((r) => r.columnAt(0) as String)
          .toSet();
      final byId = {for (final s in rows) 's/${s.$1}': s.$3};
      expect(kept, {for (final k in expected) byId[k]!});

      checkReleaseIntegrity(db); // throws on a violation
      final unattached = db.select('SELECT count(*) FROM example_sentence e '
          'WHERE e.word_sense_id IS NULL AND e.lexeme_id IS NULL AND NOT '
          'EXISTS (SELECT 1 FROM example_link l WHERE l.example_id = '
          'e.stable_id)');
      expect(unattached.first.columnAt(0), 0);
    } finally {
      db.dispose();
    }
  });

  // Pure longest-match checks over a generated lemma set.
  final lemmaSets = any.listWithLengthInRange(
      0, 12, any.listWithLengthInRange(1, 4, any.intInRange(0, 6)));
  final tokenLists = any.listWithLengthInRange(0, 20, any.intInRange(0, 6));
  const vocab = ['a', 'B', 'b', 'c', 'D', 'd'];

  // Feature: pm-1-tatoeba, Property T3: longest match over at most 6 tokens
  // Feature: pm-1-tatoeba, Property T4: exact lemma before case-folded lemma
  // **Validates: PM-1 Requirements 3.2, 3.3**
  Glados2(lemmaSets, tokenLists, ExploreConfig(numRuns: 200))
      .test('longest match and exact-before-folded', (sets, toks) {
    final lemmas = {for (final s in sets) [for (final i in s) vocab[i]].join(' ')};
    final lower = {for (final l in lemmas) l.toLowerCase()};
    List<String> lookup(String text, {required bool exact}) => exact
        ? (lemmas.contains(text) ? ['x:$text'] : const [])
        : (lower.contains(text) ? ['ci:$text'] : const []);
    final tokens = [for (final i in toks) vocab[i]];
    final matches = longestMatches(tokens, lookup, maxNgram: 6);

    var end = 0;
    for (final m in matches) {
      expect(m.start, greaterThanOrEqualTo(end), reason: 'no overlap');
      end = m.start + m.length;
      final text = tokens.sublist(m.start, end).join(' ');
      if (m.exact) {
        expect(lemmas, contains(text));
      } else {
        expect(lemmas, isNot(contains(text)), reason: 'T4');
        expect(lower, contains(text.toLowerCase()));
      }
      // No longer n-gram from the same start is a lemma in either form.
      for (var n = m.length + 1; n <= 6 && m.start + n <= tokens.length; n++) {
        final longer = tokens.sublist(m.start, m.start + n).join(' ');
        expect(lemmas.contains(longer) || lower.contains(longer.toLowerCase()),
            isFalse,
            reason: 'longer match "$longer" exists');
      }
    }
    // Every unconsumed token starts no match at all.
    final consumed = {
      for (final m in matches)
        for (var i = m.start; i < m.start + m.length; i++) i,
    };
    for (var i = 0; i < tokens.length; i++) {
      if (consumed.contains(i)) continue;
      for (var n = 1; n <= 6 && i + n <= tokens.length; n++) {
        final g = tokens.sublist(i, i + n).join(' ');
        expect(lemmas.contains(g) || lower.contains(g.toLowerCase()), isFalse,
            reason: 'token $i could start "$g"');
      }
    }
  });
}
