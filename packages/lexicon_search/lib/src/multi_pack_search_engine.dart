import 'package:lexicon_core/lexicon_core.dart';

import 'search_engine.dart';
import 'search_result.dart';

/// [SearchEngine] over a Pack_Set: one engine per pack, in pack order
/// (language-packs Requirement 4.3, decision D9).
///
/// Every pack is asked for `limit` results. The lists are merged by match
/// kind and matched field first, as `rankResults` does. Within one kind:
/// - headword matches (exact and prefix, score 0) by headword and
///   identifier, which gives the order of the unsplit release;
/// - full-text matches by their position in their pack's list, then pack
///   order, because `bm25` scores of different FTS tables are not
///   comparable;
/// - spelling suggestions by edit distance, which is computed the same way
///   in every pack.
/// Spelling suggestions are dropped when any pack has an exact headword
/// match, as a single engine does (Requirement 5.3).
final class MultiPackSearchEngine implements SearchEngine {
  MultiPackSearchEngine(List<SearchEngine> engines)
      : _engines = List.unmodifiable(engines) {
    if (engines.isEmpty) {
      throw ArgumentError.value(engines, 'engines', 'must not be empty');
    }
  }

  final List<SearchEngine> _engines;

  @override
  Future<List<SearchResult>> search(
    String query, {
    LanguageCode? sourceLanguage,
    LanguageCode? targetLanguage,
    int limit = 20,
  }) async {
    if (_engines.length == 1) {
      return _engines.single.search(query,
          sourceLanguage: sourceLanguage,
          targetLanguage: targetLanguage,
          limit: limit);
    }
    final hits = <_Hit>[];
    for (final (pack, engine) in _engines.indexed) {
      final results = await engine.search(query,
          sourceLanguage: sourceLanguage,
          targetLanguage: targetLanguage,
          limit: limit);
      for (final (position, r) in results.indexed) {
        hits.add(_Hit(r, pack, position));
      }
    }
    final exactHeadword = hits.any((h) =>
        h.result.matchedField == MatchedField.headword &&
        (h.result.matchKind == MatchKind.exact ||
            h.result.matchKind == MatchKind.exactFolded));
    if (exactHeadword) {
      hits.removeWhere((h) => h.result.matchKind == MatchKind.fuzzy);
    }
    hits.sort(_compare);
    final seen = <String>{};
    final out = <SearchResult>[];
    for (final h in hits) {
      final r = h.result;
      if (!seen.add(
          '${r.entityType.name}|${r.stableId.value}|${r.matchedField.name}')) {
        continue;
      }
      out.add(r);
      if (out.length == limit) break;
    }
    return out;
  }

  static int _compare(_Hit x, _Hit y) {
    final a = x.result, b = y.result;
    var c = a.matchKind.index.compareTo(b.matchKind.index);
    if (c != 0) return c;
    c = a.matchedField.index.compareTo(b.matchedField.index);
    if (c != 0) return c;
    switch (a.matchKind) {
      case MatchKind.text || MatchKind.textFolded:
        c = x.position.compareTo(y.position);
        if (c != 0) return c;
        c = x.pack.compareTo(y.pack);
        if (c != 0) return c;
      case MatchKind.fuzzy:
        c = a.score.compareTo(b.score);
        if (c != 0) return c;
      case MatchKind.exact ||
            MatchKind.exactFolded ||
            MatchKind.prefix ||
            MatchKind.prefixFolded:
        break;
    }
    c = a.headword.compareTo(b.headword);
    if (c != 0) return c;
    return a.stableId.value.compareTo(b.stableId.value);
  }

  /// Union of every pack's suggestions, shortest first, as a single engine
  /// ranks them.
  @override
  Future<List<String>> autocomplete(
    String prefix, {
    LanguageCode? sourceLanguage,
    int limit = 10,
  }) async {
    if (_engines.length == 1) {
      return _engines.single
          .autocomplete(prefix, sourceLanguage: sourceLanguage, limit: limit);
    }
    final lemmas = <String>{};
    for (final e in _engines) {
      lemmas.addAll(await e.autocomplete(prefix,
          sourceLanguage: sourceLanguage, limit: limit));
    }
    final ranked = lemmas.toList()
      ..sort((a, b) {
        final byLength = a.length.compareTo(b.length);
        return byLength != 0 ? byLength : a.compareTo(b);
      });
    return ranked.length <= limit ? ranked : ranked.sublist(0, limit);
  }
}

final class _Hit {
  const _Hit(this.result, this.pack, this.position);
  final SearchResult result;
  final int pack;
  final int position;
}
