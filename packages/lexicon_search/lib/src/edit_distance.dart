/// Damerau-Levenshtein edit distance (insertion, deletion, substitution and
/// transposition of adjacent characters, each costing 1), computed over Unicode
/// code points. This is the unrestricted variant (Lowrance-Wagner), so it is a
/// true metric.
///
/// The result is capped: when the true distance exceeds [maxDistance] the
/// function returns `maxDistance + 1`. Pass a large [maxDistance] for the
/// exact distance. [maxDistance] must be non-negative.
int boundedDamerauLevenshtein(String a, String b, {int maxDistance = 2}) {
  if (maxDistance < 0) {
    throw ArgumentError.value(maxDistance, 'maxDistance', 'must be >= 0');
  }
  final cap = maxDistance + 1;
  final x = a.runes.toList(growable: false);
  final y = b.runes.toList(growable: false);
  final n = x.length;
  final m = y.length;
  if ((n - m).abs() > maxDistance) return cap;
  if (n == 0) return m > maxDistance ? cap : m;
  if (m == 0) return n > maxDistance ? cap : n;

  final inf = n + m;
  // d has an extra leading row/column holding `inf` (Lowrance-Wagner).
  final d = List<List<int>>.generate(n + 2, (_) => List<int>.filled(m + 2, 0));
  d[0][0] = inf;
  for (var i = 0; i <= n; i++) {
    d[i + 1][0] = inf;
    d[i + 1][1] = i;
  }
  for (var j = 0; j <= m; j++) {
    d[0][j + 1] = inf;
    d[1][j + 1] = j;
  }
  final lastRow = <int, int>{}; // last row in x where each rune was seen
  for (var i = 1; i <= n; i++) {
    var lastMatchCol = 0;
    for (var j = 1; j <= m; j++) {
      final i1 = lastRow[y[j - 1]] ?? 0;
      final j1 = lastMatchCol;
      final int cost;
      if (x[i - 1] == y[j - 1]) {
        cost = 0;
        lastMatchCol = j;
      } else {
        cost = 1;
      }
      final sub = d[i][j] + cost;
      final ins = d[i + 1][j] + 1;
      final del = d[i][j + 1] + 1;
      final trans = d[i1][j1] + (i - i1 - 1) + 1 + (j - j1 - 1);
      var best = sub;
      if (ins < best) best = ins;
      if (del < best) best = del;
      if (trans < best) best = trans;
      d[i + 1][j + 1] = best;
    }
    lastRow[x[i - 1]] = i;
  }
  final result = d[n + 1][m + 1];
  return result > maxDistance ? cap : result;
}
