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
  KnowledgeSearchEngine(this._db);

  final KnowledgeDatabase _db;

  static final RegExp _wordChars = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);
  static const int _glossMax = 120;

  /// Maximum edit distance of a spelling suggestion (Requirement 5.3).
  static const int maxFuzzyDistance = 2;
  static const int _fuzzyCandidateLimit = 500;
  static const int _shortQueryLength = 5;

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

    final headwords =
        await _headwords(q, folded, sourceLanguage, targetLanguage, limit);
    final hasExactHeadword = headwords.any((r) =>
        r.matchKind == MatchKind.exact || r.matchKind == MatchKind.exactFolded);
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
    final vars = <Object>[f, '$f\uffff'];
    final where = StringBuffer('l.folded_lemma >= ? AND l.folded_lemma < ?');
    if (sourceLanguage != null) {
      where.write(' AND l.language_code = ?');
      vars.add(sourceLanguage.tag);
    }
    vars.add(limit);
    final rows = await _select(
        'SELECT DISTINCT l.lemma FROM lexeme l WHERE $where '
        'ORDER BY length(l.lemma), l.lemma LIMIT ?',
        vars);
    return [for (final r in rows) r.read<String>('lemma')];
  }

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

  /// Translation text match; returns the Lexeme that owns the matching
  /// WordSense (or the lexeme directly for lexeme-level translations).
  /// Matches against `folded_text`, so queries without diacritics match.
  Future<List<SearchResult>> _translations(String q, String folded,
      LanguageCode? source, LanguageCode? target, int limit) async {
    final match = _matchExpression('folded_text', _tokens(folded));
    if (match == null) return const [];
    final vars = <Object>[match];
    final where = StringBuffer('translation_fts MATCH ?');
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
        'bm25(translation_fts) AS score '
        'FROM translation_fts '
        'JOIN translation t ON t.stable_id = translation_fts.stable_id '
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
  Future<List<SearchResult>> _definitions(String q, LanguageCode? source,
      LanguageCode? target, int limit) async {
    final match = _matchExpression('definition_text', _tokens(q.toLowerCase()));
    if (match == null) return const [];
    final vars = <Object>[match];
    final where = StringBuffer('definition_fts MATCH ?');
    _addFilters(where, vars, source, target);
    vars.add(limit);
    final rows = await _select(
        'SELECT ws.stable_id, ws.lexeme_id, ws.definition_text, l.lemma, '
        'l.language_code, bm25(definition_fts) AS score '
        'FROM definition_fts '
        'JOIN word_sense ws ON ws.stable_id = definition_fts.stable_id '
        'JOIN lexeme l ON l.stable_id = ws.lexeme_id '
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

  /// Spelling suggestions: a trigram candidate set from `lemma_trigram`
  /// (any shared trigram of the raw or folded query), filtered in memory by
  /// Damerau-Levenshtein distance <= [maxFuzzyDistance] on folded lemmas.
  /// Queries shorter than 3 characters have no trigrams and use a bounded
  /// length-based candidate scan instead.
  Future<List<SearchResult>> _fuzzy(String q, String folded,
      LanguageCode? source, LanguageCode? target, int limit) async {
    final qLower = q.toLowerCase();
    final grams = <String>{
      ..._trigrams(qLower),
      ..._trigrams(folded),
    };
    final len = folded.runes.length;

    Future<List<QueryRow>> candidates(bool byTrigram) {
      final vars = <Object>[];
      final where = StringBuffer();
      final String from;
      if (byTrigram) {
        from = 'FROM lemma_trigram '
            'JOIN lexeme l ON l.stable_id = lemma_trigram.stable_id';
        where.write('lemma_trigram MATCH ?');
        vars.add(grams.map((g) => '"${g.replaceAll('"', '""')}"').join(' OR '));
      } else {
        from = 'FROM lexeme l';
        where.write('length(l.folded_lemma) BETWEEN ? AND ?');
        vars
          ..add(len > maxFuzzyDistance ? len - maxFuzzyDistance : 0)
          ..add(len + maxFuzzyDistance);
      }
      _addFilters(where, vars, source, target);
      vars.add(_fuzzyCandidateLimit);
      return _select(
          'SELECT l.stable_id, l.lemma, l.folded_lemma, l.language_code, '
          '(SELECT ws.definition_text FROM word_sense ws '
          'WHERE ws.lexeme_id = l.stable_id ORDER BY ws.sense_order LIMIT 1) '
          'AS gloss '
          '$from WHERE $where LIMIT ?',
          vars);
    }

    // A single edit can destroy up to three trigrams, so short queries may
    // share none with a close lemma; they also get a length-bounded scan.
    final rows = <QueryRow>[
      if (grams.isNotEmpty) ...await candidates(true),
      if (grams.isEmpty || len <= _shortQueryLength) ...await candidates(false),
    ];

    final out = <SearchResult>[];
    final seen = <String>{};
    for (final r in rows) {
      if (!seen.add(r.read<String>('stable_id'))) continue;
      final lemma = r.read<String>('lemma');
      final distance = boundedDamerauLevenshtein(
          folded, r.read<String>('folded_lemma'),
          maxDistance: maxFuzzyDistance);
      if (distance == 0 || distance > maxFuzzyDistance) continue;
      // Exact-diacritic spellings sort ahead of folded-only ones (5.7).
      final rawDistance = boundedDamerauLevenshtein(qLower, lemma.toLowerCase(),
          maxDistance: 1 << 20);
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
        score: distance + rawDistance / 1000,
      ));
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
    return text.length <= _glossMax ? text : '${text.substring(0, _glossMax - 1)}…';
  }

  Future<List<QueryRow>> _select(String sql, List<Object> vars) =>
      _db.customSelect(sql, variables: [for (final v in vars) Variable(v)]).get();
}
