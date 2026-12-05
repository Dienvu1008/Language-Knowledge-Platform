import 'search_result.dart';

/// Orders [results] best-first and removes duplicates.
///
/// Order: [MatchKind] (exact headword, folded-exact, prefix, folded prefix,
/// text, folded text), then [MatchedField], then `bm25` score, then headword
/// and identifier for determinism. Duplicates (same matched entity and field)
/// keep the best-ranked occurrence.
///
/// An exact-diacritic match ranks above a folded-only match because
/// [MatchKind.exact] precedes [MatchKind.exactFolded] (likewise for prefix and
/// text matches; Requirement 5.7). Spelling suggestions ([MatchKind.fuzzy])
/// come last and are ordered by edit distance, carried in `score`.
List<SearchResult> rankResults(Iterable<SearchResult> results) {
  final sorted = results.toList()..sort(_compare);
  final seen = <String>{};
  return [
    for (final r in sorted)
      if (seen.add('${r.entityType.name}|${r.stableId.value}|${r.matchedField.name}')) r,
  ];
}

int _compare(SearchResult a, SearchResult b) {
  var c = a.matchKind.index.compareTo(b.matchKind.index);
  if (c != 0) return c;
  c = a.matchedField.index.compareTo(b.matchedField.index);
  if (c != 0) return c;
  c = a.score.compareTo(b.score);
  if (c != 0) return c;
  c = a.headword.compareTo(b.headword);
  if (c != 0) return c;
  return a.stableId.value.compareTo(b.stableId.value);
}
