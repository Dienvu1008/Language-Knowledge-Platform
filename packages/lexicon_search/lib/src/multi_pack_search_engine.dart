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
  /// [languages], when given, holds the lexeme languages of each engine's
  /// pack (same order). A search or autocomplete with a source language
  /// then skips the packs without that language: their results would all
  /// be filtered out (vocabulary-selection Requirement 6, D10).
  ///
  /// A null entry in [languages] means the engine may hold any language
  /// (the user dictionary). Results of the engine at [preferred] rank before
  /// the others within the same match kind and field (user-dictionary D6).
  MultiPackSearchEngine(List<SearchEngine> engines,
      {List<Set<LanguageCode>?>? languages, int? preferred})
      : _engines = List.unmodifiable(engines),
        _languages = languages == null ? null : List.unmodifiable(languages),
        _preferred = preferred {
    if (engines.isEmpty) {
      throw ArgumentError.value(engines, 'engines', 'must not be empty');
    }
    if (languages != null && languages.length != engines.length) {
      throw ArgumentError.value(
          languages.length, 'languages', 'must match the engines');
    }
    if (preferred != null && (preferred < 0 || preferred >= engines.length)) {
      throw RangeError.index(preferred, engines, 'preferred');
    }
  }

  final List<SearchEngine> _engines;
  final List<Set<LanguageCode>?>? _languages;
  final int? _preferred;

  /// The engines (with their pack positions) that can hold lexemes of
  /// [source]; all of them without a source language.
  List<(int, SearchEngine)> _for(LanguageCode? source) => [
        for (final (i, e) in _engines.indexed)
          if (source == null ||
              _languages == null ||
              _languages[i] == null ||
              _languages[i]!.contains(source))
            (i, e),
      ];

  @override
  Future<List<SearchResult>> search(
    String query, {
    LanguageCode? sourceLanguage,
    LanguageCode? targetLanguage,
    int limit = 20,
  }) async {
    final engines = _for(sourceLanguage);
    if (engines.isEmpty) return const [];
    if (engines.length == 1) {
      return engines.single.$2.search(query,
          sourceLanguage: sourceLanguage,
          targetLanguage: targetLanguage,
          limit: limit);
    }
    final hits = <_Hit>[];
    for (final (pack, engine) in engines) {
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
    hits.sort((x, y) => _compare(x, y, _preferred));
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

  static int _compare(_Hit x, _Hit y, int? preferred) {
    final a = x.result, b = y.result;
    var c = a.matchKind.index.compareTo(b.matchKind.index);
    if (c != 0) return c;
    c = a.matchedField.index.compareTo(b.matchedField.index);
    if (c != 0) return c;
    if (preferred != null) {
      c = (x.pack == preferred ? 0 : 1).compareTo(y.pack == preferred ? 0 : 1);
      if (c != 0) return c;
    }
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
    final engines = _for(sourceLanguage);
    if (engines.isEmpty) return const [];
    if (engines.length == 1) {
      return engines.single.$2
          .autocomplete(prefix, sourceLanguage: sourceLanguage, limit: limit);
    }
    final lemmas = <String>{};
    for (final (_, e) in engines) {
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
