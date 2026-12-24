import 'dart:math';

import 'package:drift/drift.dart' show QueryRow, Variable;
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;

import 'edit_distance.dart';
import 'ranking.dart';
import 'search_result.dart';
import 'text_folding.dart';

/// Offline dictionary search over the Knowledge_Database (Requirement 5).
abstract class SearchEngine {
  /// Searches headwords, translations and definitions.
  ///
  /// [sourceLanguage] restricts the headword language (Requirement 5.10).
  /// [targetLanguage] restricts to entries that have a translation into that
  /// language; for translation matches it restricts the translation language.
  /// An empty or whitespace-only [query] returns `[]` without touching the
  /// database (Requirement 5.13).
  Future<List<SearchResult>> search(
    String query, {
    LanguageCode? sourceLanguage,
    LanguageCode? targetLanguage,
    int limit = 20,
  });

  /// Headwords starting with [prefix], shortest first (Requirement 5.2).
  Future<List<String>> autocomplete(
    String prefix, {
    LanguageCode? sourceLanguage,
    int limit = 10,
  });
}

/// [SearchEngine] backed by SQLite (B-tree indexes and FTS5) in a local
/// [KnowledgeDatabase]. It makes no network calls (Requirement 5.11).
///
/// Multiword expressions are ordinary Lexemes whose lemma contains spaces, so
/// they match as single entries by exact and prefix lookup (Requirement 5.8).
final class KnowledgeSearchEngine implements SearchEngine {
  KnowledgeSearchEngine(this._db,
      {this.definitionRankLimit = defaultDefinitionRankLimit});

  final KnowledgeDatabase _db;

  /// See [defaultDefinitionRankLimit]; smaller in tests.
  final int definitionRankLimit;

  static final RegExp _wordChars = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);
  static const int _glossMax = 120;

  /// Maximum edit distance of a spelling suggestion (Requirement 5.3).
  static const int maxFuzzyDistance = 2;
  static const int _fuzzyCandidateLimit = 500;

  /// FTS5 matches ranked by `bm25` and kept before joining to the entity
  /// tables (task 19.3). Joining every match first made very common terms
  /// slow: "người" occurs in tens of thousands of glosses (388 ms -> 32 ms on
  /// the 2026.12.08 release). Language filters apply after the cap, so the
  /// cap is generous; headword matches do not go through this path and
  /// always keep their place ahead of definition and translation matches.
  static int _ftsCandidates(int limit) => max(limit * 10, 200);

  /// Above this many matching senses a definition search is not ranked:
  /// the first [_ftsCandidates] matches are taken in index order. `bm25`
  /// scores every match, and very common words match a large share of all
  /// definitions ("the" 62,000 of 221,000 senses of en-ext 2026.12.18,
  /// 85 ms ranked against 1 ms unranked; "a" 43 %, 200 ms). Such matches
  /// say little about the query, and headword matches still come first
  /// (release-readiness, cause A chosen by the user on 2026-12-21).
  static const int defaultDefinitionRankLimit = 5000;

  /// Bound parameters per `IN (...)` lookup of one-edit variants.
  static const int _variantChunk = 400;

  /// Characters tried for substitutions and insertions. Folded lemmas carry
  /// no diacritics, so Latin letters cover English and Vietnamese; letters
  /// of the query itself are added for other scripts.
  static const String _editAlphabet = "abcdefghijklmnopqrstuvwxyz -'";

  static bool _sameLetters(String a, String b) {
    if (a.length != b.length) return false;
    final x = a.runes.toList()..sort();
    final y = b.runes.toList()..sort();
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  /// Every string one edit away from [word] (excluding [word] itself).
  static Set<String> _oneEditVariants(String word) {
    final chars = word.runes.map(String.fromCharCode).toList();
    final alphabet = <String>{
      ..._editAlphabet.split(''),
      ...chars,
    };
    final n = chars.length;
    String join(List<String> parts) => parts.join();
    final out = <String>{};
    for (var i = 0; i < n; i++) {
      out.add(join([...chars.sublist(0, i), ...chars.sublist(i + 1)]));
      if (i + 1 < n) {
        out.add(join([
          ...chars.sublist(0, i),
          chars[i + 1],
          chars[i],
          ...chars.sublist(i + 2),
        ]));
      }
      for (final c in alphabet) {
        out.add(join([...chars.sublist(0, i), c, ...chars.sublist(i + 1)]));
      }
    }
    for (var i = 0; i <= n; i++) {
      for (final c in alphabet) {
        out.add(join([...chars.sublist(0, i), c, ...chars.sublist(i)]));
      }
    }
    out
      ..remove(word)
      ..removeWhere((v) => v.trim().isEmpty);
    return out;
  }

  @override
  Future<List<SearchResult>> search(
    String query, {
    LanguageCode? sourceLanguage,
    LanguageCode? targetLanguage,
    int limit = 20,
  }) async {
    final q = normalizeQuery(query);
    if (q.isEmpty || limit <= 0) return const [];
    final folded = foldDiacritics(q);

    final headwords = [
      ...await _headwords(q, folded, sourceLanguage, targetLanguage, limit),
      if (q.runes.any(isHanRune))
        ...await _traditional(q, sourceLanguage, targetLanguage, limit),
      ...await _forms(q, sourceLanguage, targetLanguage, limit),
    ];
    // A form match does not count: the query may still be a typo of a
    // headword (as in MultiPackSearchEngine).
    final hasExactHeadword = headwords.any((r) =>
        r.matchedField == MatchedField.headword &&
        (r.matchKind == MatchKind.exact ||
            r.matchKind == MatchKind.exactFolded));
    final candidates = <SearchResult>[
      ...headwords,
      ...await _translations(q, folded, sourceLanguage, targetLanguage, limit),
      ...await _definitions(q, sourceLanguage, targetLanguage, limit),
      // Spelling suggestions only when no headword matches exactly (5.3).
      if (!hasExactHeadword)
        ...await _fuzzy(q, folded, sourceLanguage, targetLanguage, limit),
    ];
    final ranked = rankResults(candidates);
    return ranked.length <= limit ? ranked : ranked.sublist(0, limit);
  }

  @override
  Future<List<String>> autocomplete(
    String prefix, {
    LanguageCode? sourceLanguage,
    int limit = 10,
  }) async {
    final p = normalizeQuery(prefix);
    if (p.isEmpty || limit <= 0) return const [];
    final f = foldDiacritics(p);
    // Read a bounded number of candidates per language in index order
    // (language_code, folded_lemma), then rank the shortest first. Sorting
    // every prefix match by length does not scale: "ho" matches 16,000
    // lexemes in the full English-Vietnamese release.
    final candidateLimit = max(limit * 20, 200);
    final languages =
        sourceLanguage == null ? await _languages() : [sourceLanguage.tag];
    final lemmas = <String>{};
    for (final lang in languages) {
      final rows = await _select(
          'SELECT l.lemma FROM lexeme l WHERE l.language_code = ? '
          'AND l.folded_lemma >= ? AND l.folded_lemma < ? '
          'ORDER BY l.folded_lemma LIMIT ?',
          [lang, f, '$f\uffff', candidateLimit]);
      for (final r in rows) {
        lemmas.add(r.read<String>('lemma'));
      }
    }
    final ranked = lemmas.toList()
      ..sort((a, b) {
        final byLength = a.length.compareTo(b.length);
        return byLength != 0 ? byLength : a.compareTo(b);
      });
    return ranked.length <= limit ? ranked : ranked.sublist(0, limit);
  }

  List<String>? _languageCache;

  /// Language codes present in the release. The Knowledge_Database is
  /// read-only, so the list is read once.
  Future<List<String>> _languages() async => _languageCache ??= [
        for (final r
            in await _select('SELECT code FROM language ORDER BY code', []))
          r.read<String>('code'),
      ];

  // -------------------------------------------------------------------------
  // Query paths
  // -------------------------------------------------------------------------

  /// Exact and prefix headword matches in one range scan over
  /// `folded_lemma`; classified afterwards by whether diacritics also match.
  Future<List<SearchResult>> _headwords(String q, String folded,
      LanguageCode? source, LanguageCode? target, int limit) async {
    final vars = <Object>[folded, '$folded\uffff'];
    final where = StringBuffer('l.folded_lemma >= ? AND l.folded_lemma < ?');
    _addFilters(where, vars, source, target);
    final qLower = q.toLowerCase();
    // Rank by match class before LIMIT. Many lemmas can share one folded
    // form (Vietnamese "chay" folds 15 lexemes), so cutting on
    // `folded_lemma, lemma` alone could drop the exact match (Req 5.1).
    // SQLite lower() only folds ASCII, so compare the raw query as well.
    vars.addAll([q, qLower, folded, q.length, q, q.length, qLower, limit]);
    final rows = await _select(
        'SELECT l.stable_id, l.lemma, l.folded_lemma, l.language_code, '
        '(SELECT ws.definition_text FROM word_sense ws '
        'WHERE ws.lexeme_id = l.stable_id ORDER BY ws.sense_order LIMIT 1) '
        'AS gloss '
        'FROM lexeme l WHERE $where '
        'ORDER BY CASE '
        'WHEN l.lemma = ? OR lower(l.lemma) = ? THEN 0 '
        'WHEN l.folded_lemma = ? THEN 1 '
        'WHEN substr(l.lemma, 1, ?) = ? '
        'OR substr(lower(l.lemma), 1, ?) = ? THEN 2 '
        'ELSE 3 END, '
        'length(l.folded_lemma), l.folded_lemma, l.lemma LIMIT ?',
        vars);

    return [
      for (final r in rows)
        () {
          final lemma = r.read<String>('lemma');
          final lemmaLower = lemma.toLowerCase();
          final isExactFold = r.read<String>('folded_lemma') == folded;
          final kind = isExactFold
              ? (lemmaLower == qLower ? MatchKind.exact : MatchKind.exactFolded)
              : (lemmaLower.startsWith(qLower)
                  ? MatchKind.prefix
                  : MatchKind.prefixFolded);
          return SearchResult(
            entityType: SearchEntityType.lexeme,
            matchedField: MatchedField.headword,
            matchKind: kind,
            stableId: StableId(r.read<String>('stable_id')),
            lexemeId: StableId(r.read<String>('stable_id')),
            headword: lemma,
            gloss: _short(r.readNullable<String>('gloss')),
            languageCode: LanguageCode(r.read<String>('language_code')),
          );
        }(),
    ];
  }

  /// Exact and prefix matches of a Chinese query against Traditional
  /// spellings (`lexeme_form` of kind `traditional`, chinese-language D9),
  /// returned as headword matches of their Lexeme.
  Future<List<SearchResult>> _traditional(String q, LanguageCode? source,
      LanguageCode? target, int limit) async {
    final vars = <Object>[q, '$q\uffff'];
    final where = StringBuffer("f.form_text >= ? AND f.form_text < ? "
        "AND f.kind = 'traditional'");
    _addFilters(where, vars, source, target);
    vars.addAll([q, limit]);
    final rows = await _select(
        'SELECT l.stable_id, l.lemma, l.language_code, f.form_text, '
        '(SELECT ws.definition_text FROM word_sense ws '
        'WHERE ws.lexeme_id = l.stable_id ORDER BY ws.sense_order LIMIT 1) '
        'AS gloss '
        // CROSS JOIN keeps lexeme_form outermost, so the form_text index
        // is used. With a plain JOIN SQLite scanned every lexeme of the
        // language and its forms (1 s on zh-core, 52 s on a full release).
        'FROM lexeme_form f CROSS JOIN lexeme l ON l.stable_id = f.lexeme_id '
        'WHERE $where ORDER BY f.form_text <> ?, length(f.form_text), '
        'f.form_text, l.stable_id LIMIT ?',
        vars);
    return [
      for (final r in rows)
        SearchResult(
          entityType: SearchEntityType.lexeme,
          matchedField: MatchedField.headword,
          matchKind: r.read<String>('form_text') == q
              ? MatchKind.exact
              : MatchKind.prefix,
          stableId: StableId(r.read<String>('stable_id')),
          lexemeId: StableId(r.read<String>('stable_id')),
          headword: r.read<String>('lemma'),
          gloss: _short(r.readNullable<String>('gloss')),
          languageCode: LanguageCode(r.read<String>('language_code')),
        ),
    ];
  }

  /// Lexemes with a form equal to the query ("children" -> child, "Häuser"
  /// -> Haus, "went" -> go), as exact [MatchedField.form] matches: after
  /// exact headwords, before prefixes. Lemma forms are headword matches and
  /// Traditional spellings have their own path ([_traditional]). The query
  /// is compared as typed, in lower case and with a capital first letter
  /// (German nouns); `lexeme_form` has no folded column.
  Future<List<SearchResult>> _forms(String q, LanguageCode? source,
      LanguageCode? target, int limit) async {
    final lower = q.toLowerCase();
    final capital = lower.isEmpty
        ? lower
        : '${String.fromCharCode(lower.runes.first).toUpperCase()}'
            '${lower.substring(String.fromCharCode(lower.runes.first).length)}';
    final spellings = {q, lower, capital}.toList();
    final vars = <Object>[...spellings];
    final where = StringBuffer(
        'f.form_text IN (${List.filled(spellings.length, '?').join(',')}) '
        "AND f.kind NOT IN ('lemma', 'traditional') "
        'AND lower(l.lemma) <> ?');
    vars.add(lower);
    // Alternative spellings only for languages that do not inflect; see
    // [uninflectedLanguages] ("cái" would find 919 Vietnamese lexemes).
    if (uninflectedLanguages.isNotEmpty) {
      where.write(' AND NOT (l.language_code IN '
          '(${List.filled(uninflectedLanguages.length, '?').join(',')}) '
          "AND f.kind IN ('plural', 'inflection', 'comparative', "
          "'superlative'))");
      vars.addAll(uninflectedLanguages);
    }
    _addFilters(where, vars, source, target);
    vars.add(limit);
    final rows = await _select(
        'SELECT DISTINCT l.stable_id, l.lemma, l.language_code, '
        '(SELECT ws.definition_text FROM word_sense ws '
        'WHERE ws.lexeme_id = l.stable_id ORDER BY ws.sense_order LIMIT 1) '
        'AS gloss '
        // CROSS JOIN keeps lexeme_form outermost (form_text index), as in
        // [_traditional].
        'FROM lexeme_form f CROSS JOIN lexeme l ON l.stable_id = f.lexeme_id '
        'WHERE $where ORDER BY l.lemma, l.stable_id LIMIT ?',
        vars);
    return [
      for (final r in rows)
        SearchResult(
          entityType: SearchEntityType.lexeme,
          matchedField: MatchedField.form,
          matchKind: MatchKind.exact,
          stableId: StableId(r.read<String>('stable_id')),
          lexemeId: StableId(r.read<String>('stable_id')),
          headword: r.read<String>('lemma'),
          gloss: _short(r.readNullable<String>('gloss')),
          languageCode: LanguageCode(r.read<String>('language_code')),
        ),
    ];
  }

  /// Translation text match; returns the Lexeme that owns the matching
  /// WordSense (or the lexeme directly for lexeme-level translations).
  /// Matches against `folded_text`, so queries without diacritics match.
  Future<List<SearchResult>> _translations(String q, String folded,
      LanguageCode? source, LanguageCode? target, int limit) async {
    final match = _matchExpression('folded_text', _tokens(folded));
    if (match == null) return const [];
    final vars = <Object>[match, _ftsCandidates(limit)];
    final where = StringBuffer('1');
    if (source != null) {
      where.write(' AND l.language_code = ?');
      vars.add(source.tag);
    }
    if (target != null) {
      where.write(' AND t.target_language_code = ?');
      vars.add(target.tag);
    }
    vars.add(limit);
    final rows = await _select(
        'SELECT l.stable_id, l.lemma, l.language_code, t.target_text, '
        'm.rank AS score '
        'FROM (SELECT stable_id, rank FROM translation_fts '
        'WHERE translation_fts MATCH ? ORDER BY rank LIMIT ?) m '
        'JOIN translation t ON t.stable_id = m.stable_id '
        'LEFT JOIN word_sense tws ON tws.stable_id = t.word_sense_id '
        'JOIN lexeme l ON l.stable_id = COALESCE(tws.lexeme_id, t.lexeme_id) '
        'WHERE $where ORDER BY score, l.lemma LIMIT ?',
        vars);

    final qLower = q.toLowerCase();
    return [
      for (final r in rows)
        () {
          final text = r.read<String>('target_text');
          return SearchResult(
            entityType: SearchEntityType.lexeme,
            matchedField: MatchedField.translation,
            matchKind: text.toLowerCase().contains(qLower)
                ? MatchKind.text
                : MatchKind.textFolded,
            stableId: StableId(r.read<String>('stable_id')),
            lexemeId: StableId(r.read<String>('stable_id')),
            headword: r.read<String>('lemma'),
            gloss: _short(text),
            languageCode: LanguageCode(r.read<String>('language_code')),
            score: r.read<double>('score'),
          );
        }(),
    ];
  }

  /// Definition word match; returns the matching WordSenses. `definition_fts`
  /// has no folded column, so this path is diacritic-sensitive.
  Future<List<SearchResult>> _definitions(
      String q, LanguageCode? source, LanguageCode? target, int limit) async {
    final match = _matchExpression('definition_text', _tokens(q.toLowerCase()));
    if (match == null) return const [];
    // Count up to the limit only; reading 5,001 doclist entries is cheap.
    final common = (await _select(
                'SELECT count(*) AS n FROM (SELECT 1 FROM definition_fts '
                'WHERE definition_fts MATCH ? LIMIT ?)',
                [match, definitionRankLimit + 1]))
            .single
            .read<int>('n') >
        definitionRankLimit;
    final candidates = common
        ? 'SELECT stable_id, 0.0 AS rank FROM definition_fts '
            'WHERE definition_fts MATCH ? LIMIT ?'
        : 'SELECT stable_id, rank FROM definition_fts '
            'WHERE definition_fts MATCH ? ORDER BY rank LIMIT ?';
    final vars = <Object>[match, _ftsCandidates(limit)];
    final where = StringBuffer('1');
    _addFilters(where, vars, source, target);
    vars.add(limit);
    final rows = await _select(
        'SELECT ws.stable_id, ws.lexeme_id, ws.definition_text, l.lemma, '
        'l.language_code, m.rank AS score '
        // CROSS JOIN keeps the FTS candidates outermost. Without the ORDER
        // BY rank of the ranked path, SQLite otherwise scans every lexeme
        // of the language and probes the candidates (3.2 s for "the" on
        // the 2026.12.18 en-ext pack).
        'FROM ($candidates) m '
        'CROSS JOIN word_sense ws ON ws.stable_id = m.stable_id '
        'CROSS JOIN lexeme l ON l.stable_id = ws.lexeme_id '
        'WHERE $where ORDER BY score, l.lemma LIMIT ?',
        vars);

    return [
      for (final r in rows)
        SearchResult(
          entityType: SearchEntityType.wordSense,
          matchedField: MatchedField.definition,
          matchKind: MatchKind.text,
          stableId: StableId(r.read<String>('stable_id')),
          lexemeId: StableId(r.read<String>('lexeme_id')),
          headword: r.read<String>('lemma'),
          gloss: _short(r.read<String>('definition_text')),
          languageCode: LanguageCode(r.read<String>('language_code')),
          score: r.read<double>('score'),
        ),
    ];
  }

  /// Spelling suggestions within Damerau-Levenshtein distance
  /// [maxFuzzyDistance] of the folded query (Requirement 5.3), in two steps:
  ///
  /// 1. Every string one edit away from the folded query (deletion,
  ///    adjacent transposition, substitution, insertion) is looked up exactly
  ///    through the `folded_lemma` index. This is cheap and finds the most
  ///    common typos, including short words whose trigrams one edit destroys.
  /// 2. Only if step 1 found fewer than [limit] suggestions: the lemmas
  ///    sharing the most trigrams with the query, ranked by FTS5, filtered
  ///    in memory by distance. This reaches distance 2.
  Future<List<SearchResult>> _fuzzy(String q, String folded,
      LanguageCode? source, LanguageCode? target, int limit) async {
    final qLower = q.toLowerCase();
    final grams = <String>{
      ..._trigrams(qLower),
      ..._trigrams(folded),
    };
    const select = 'SELECT l.stable_id, l.lemma, l.folded_lemma, '
        'l.language_code, (SELECT ws.definition_text FROM word_sense ws '
        'WHERE ws.lexeme_id = l.stable_id ORDER BY ws.sense_order LIMIT 1) '
        'AS gloss ';

    Future<List<QueryRow>> byEdits() async {
      final variants = _oneEditVariants(folded).toList();
      final rows = <QueryRow>[];
      for (var i = 0; i < variants.length; i += _variantChunk) {
        final chunk =
            variants.sublist(i, min(i + _variantChunk, variants.length));
        final vars = <Object>[...chunk];
        final where = StringBuffer(
            'l.folded_lemma IN (${List.filled(chunk.length, '?').join(',')})');
        _addFilters(where, vars, source, target);
        vars.add(_fuzzyCandidateLimit);
        rows.addAll(
            await _select('$select FROM lexeme l WHERE $where LIMIT ?', vars));
      }
      return rows;
    }

    Future<List<QueryRow>> byTrigrams() {
      final vars = <Object>[
        grams.map((g) => '"${g.replaceAll('"', '""')}"').join(' OR '),
        _fuzzyCandidateLimit,
      ];
      final where = StringBuffer('1');
      _addFilters(where, vars, source, target);
      // CROSS JOIN keeps the ranked trigram matches outermost, so each
      // lexeme is read by its key. With a plain JOIN SQLite scanned every
      // lexeme of the language and probed the matches (about 500 ms on the
      // 2026.12.18 en-ext and de-ext packs, against 1 to 24 ms for the FTS
      // step itself).
      return _select(
          '$select FROM (SELECT stable_id, rank FROM lemma_trigram '
          'WHERE lemma_trigram MATCH ? ORDER BY rank LIMIT ?) tg '
          'CROSS JOIN lexeme l ON l.stable_id = tg.stable_id '
          'WHERE $where ORDER BY tg.rank',
          vars);
    }

    final out = <SearchResult>[];
    final seen = <String>{};
    void collect(List<QueryRow> rows) {
      for (final r in rows) {
        if (!seen.add(r.read<String>('stable_id'))) continue;
        final lemma = r.read<String>('lemma');
        final distance = boundedDamerauLevenshtein(
            folded, r.read<String>('folded_lemma'),
            maxDistance: maxFuzzyDistance);
        if (distance == 0 || distance > maxFuzzyDistance) continue;
        final lemmaFolded = r.read<String>('folded_lemma');
        // Tie-breaks within one edit distance; together they stay below 0.5
        // so the edit distance always decides first.
        var tie = 0.0;
        // Exact-diacritic spellings sort ahead of folded-only ones (5.7).
        // Only meaningful when the query itself carries diacritics.
        if (qLower != folded) {
          final rawDistance = boundedDamerauLevenshtein(
              qLower, lemma.toLowerCase(),
              maxDistance: 4);
          tie += rawDistance * 0.1;
        }
        // A lowercase query is more likely a common word than an acronym.
        if (q == qLower && lemma != lemma.toLowerCase()) tie += 0.05;
        // Typos rarely change the first letter.
        if (lemmaFolded.isNotEmpty &&
            folded.isNotEmpty &&
            lemmaFolded.runes.first != folded.runes.first) {
          tie += 0.02;
        }
        // Swapped letters are the most common typing slip: prefer lemmas
        // made of the same letters as the query.
        if (!_sameLetters(lemmaFolded, folded)) tie += 0.01;
        tie += min((lemmaFolded.length - folded.length).abs(), 9) * 0.001;
        final id = StableId(r.read<String>('stable_id'));
        out.add(SearchResult(
          entityType: SearchEntityType.lexeme,
          matchedField: MatchedField.headword,
          matchKind: MatchKind.fuzzy,
          stableId: id,
          lexemeId: id,
          headword: lemma,
          gloss: _short(r.readNullable<String>('gloss')),
          languageCode: LanguageCode(r.read<String>('language_code')),
          score: distance + tie,
        ));
      }
    }

    collect(await byEdits());
    final lemmas = {for (final r in out) r.headword.toLowerCase()};
    // The trigram step only runs for single words. A phrase shares common
    // trigrams ("ter", " in") with millions of lemmas, and ranking them cost
    // ~280 ms for "interested in" on the 2026.12.08 release (task 19.3);
    // one-edit typos in phrases are still found by step 1.
    if (lemmas.length < limit && grams.isNotEmpty && !folded.contains(' ')) {
      collect(await byTrigrams());
    }
    return out;
  }

  /// Distinct lower-case character trigrams of [text] (empty if shorter than 3).
  Set<String> _trigrams(String text) {
    final runes = text.runes.toList(growable: false);
    return {
      for (var i = 0; i + 3 <= runes.length; i++)
        String.fromCharCodes(runes.sublist(i, i + 3)),
    };
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  /// Adds the source filter and the "has a translation into target" filter
  /// for queries aliasing the lexeme table as `l`.
  void _addFilters(StringBuffer where, List<Object> vars, LanguageCode? source,
      LanguageCode? target) {
    if (source != null) {
      where.write(' AND l.language_code = ?');
      vars.add(source.tag);
    } else {
      // The lexeme indexes lead with language_code; naming every language
      // lets SQLite use them for folded_lemma ranges instead of scanning.
      where.write(' AND l.language_code IN (SELECT code FROM language)');
    }
    if (target != null) {
      where.write(' AND EXISTS (SELECT 1 FROM translation ft '
          'LEFT JOIN word_sense fws ON fws.stable_id = ft.word_sense_id '
          'WHERE ft.target_language_code = ? '
          'AND COALESCE(fws.lexeme_id, ft.lexeme_id) = l.stable_id)');
      vars.add(target.tag);
    }
  }

  List<String> _tokens(String text) =>
      [for (final m in _wordChars.allMatches(text)) m.group(0)!];

  /// FTS5 expression requiring every token (AND) in [column]. Tokens contain
  /// only letters, marks and digits, so quoting them needs no escaping.
  /// Returns null when there is nothing to search for.
  String? _matchExpression(String column, List<String> tokens) {
    if (tokens.isEmpty) return null;
    return '$column : (${tokens.map((t) => '"$t"').join(' ')})';
  }

  String _short(String? text) {
    if (text == null) return '';
    return text.length <= _glossMax
        ? text
        : '${text.substring(0, _glossMax - 1)}…';
  }

  Future<List<QueryRow>> _select(String sql, List<Object> vars) => _db
      .customSelect(sql, variables: [for (final v in vars) Variable(v)]).get();
}
