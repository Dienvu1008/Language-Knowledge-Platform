import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:glados/glados.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';

import 'fixture.dart';

/// Independent reference: optimal-string-alignment (Damerau-Levenshtein with
/// adjacent transpositions) distance over code points.
int referenceDistance(String a, String b) {
  final x = a.runes.toList(), y = b.runes.toList();
  final d = List.generate(x.length + 1, (_) => List.filled(y.length + 1, 0));
  for (var i = 0; i <= x.length; i++) {
    d[i][0] = i;
  }
  for (var j = 0; j <= y.length; j++) {
    d[0][j] = j;
  }
  for (var i = 1; i <= x.length; i++) {
    for (var j = 1; j <= y.length; j++) {
      final cost = x[i - 1] == y[j - 1] ? 0 : 1;
      var v = [d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost]
          .reduce((p, q) => p < q ? p : q);
      if (i > 1 && j > 1 && x[i - 1] == y[j - 2] && x[i - 2] == y[j - 1]) {
        final t = d[i - 2][j - 2] + 1;
        if (t < v) v = t;
      }
      d[i][j] = v;
    }
  }
  return d[x.length][y.length];
}

const _headwords = {'run': 'run', 'runner': 'runner', 'run away': 'run away', 'mèo': 'meo'};
const _bases = ['run', 'runner', 'run away', 'mèo', 'meo', 'sprint', 'a'];
const _letters = 'abcdefghijklmnopqrstuvwxyz';

/// Applies up to [edits.length] random single-character edits to [base].
String mutate(String base, List<int> edits) {
  final chars = base.runes.map(String.fromCharCode).toList();
  for (final e in edits) {
    final pos = chars.isEmpty ? 0 : (e ~/ 3) % (chars.length + 1);
    final ch = _letters[(e ~/ 7) % _letters.length];
    switch (e % 3) {
      case 0:
        chars.insert(pos, ch);
      case 1:
        if (chars.isNotEmpty) chars.removeAt(pos % chars.length);
      default:
        if (chars.isNotEmpty) chars[pos % chars.length] = ch;
    }
  }
  return chars.join();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KnowledgeDatabase db;
  late SearchEngine engine;

  setUpAll(() async {
    db = await buildFixtureDatabase();
    engine = KnowledgeSearchEngine(db);
  });
  tearDownAll(() => db.close());

  // Feature: language-knowledge-platform, Property 14: Fuzzy suggestions stay within edit distance 2
  // **Validates: Requirements 5.3**
  Glados3<int, List<int>, int>(
    any.intInRange(0, _bases.length),
    any.listWithLengthInRange(0, 5, any.intInRange(0, 1000)),
    any.intInRange(0, 1000),
    ExploreConfig(numRuns: 100),
  ).test('every fuzzy suggestion is within Damerau-Levenshtein distance 2',
      (baseIdx, edits, _) async {
    final query = mutate(_bases[baseIdx], edits);
    final results = await engine.search(query);
    final fuzzy = results.where((r) => r.matchKind == MatchKind.fuzzy);
    final trimmed = query.trim().toLowerCase();
    final exactHeadword = _headwords.entries.any((e) =>
        e.key == trimmed || e.value == trimmed);

    if (exactHeadword) {
      expect(fuzzy, isEmpty, reason: 'query "$query" matches a headword');
    }
    for (final r in fuzzy) {
      final folded = _headwords[r.headword.toLowerCase()]!;
      final dist = [
        referenceDistance(trimmed, r.headword.toLowerCase()),
        referenceDistance(trimmed, folded),
      ].reduce((a, b) => a < b ? a : b);
      expect(dist, inInclusiveRange(1, 2),
          reason: 'query "$query" suggested "${r.headword}"');
    }
  });
}
