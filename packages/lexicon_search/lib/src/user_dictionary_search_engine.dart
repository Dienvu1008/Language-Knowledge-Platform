import 'package:drift/drift.dart' show QueryRow, Variable;
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show UserDatabase;

import 'ranking.dart';
import 'search_engine.dart';
import 'search_result.dart';
import 'text_folding.dart';

/// [SearchEngine] over the private user dictionary in the User_Database
/// (user-dictionary Requirement 4). Results have the same match kinds,
/// fields and filters as [KnowledgeSearchEngine]:
/// - User_Entry headwords: exact, folded, prefix and folded prefix;
/// - User_Translations: text (and folded) contained in the translation;
/// - User_Senses: definition text containing every query word.
///
/// The user tables are small (Requirement 7.2 budgets 10,000 entries), so
/// text matches use `LIKE` scans instead of FTS. [hostSenses] and
/// [hostLexemes] name the dataset Lexeme of a User_Translation attached to
/// a pack sense; such a translation is left out when its pack is not
/// installed. There are no spelling suggestions for user entries.
final class UserDictionarySearchEngine implements SearchEngine {
  UserDictionarySearchEngine(this._db,
      {WordSenseRepository? hostSenses, LexemeRepository? hostLexemes})
      : _hostSenses = hostSenses,
        _hostLexemes = hostLexemes;

  final UserDatabase _db;
  final WordSenseRepository? _hostSenses;
  final LexemeRepository? _hostLexemes;

  static const int _glossMax = 120;
  static final RegExp _wordChars = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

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
    final ranked = rankResults([
      ...await _headwords(q, folded, sourceLanguage, targetLanguage, limit),
      ...await _translations(q, folded, sourceLanguage, targetLanguage, limit),
      ...await _definitions(q, sourceLanguage, targetLanguage, limit),
    ]);
    return ranked.length <= limit ? ranked : ranked.sublist(0, limit);
  }

  @override
  Future<List<String>> autocomplete(String prefix,
      {LanguageCode? sourceLanguage, int limit = 10}) async {
    final p = normalizeQuery(prefix);
    if (p.isEmpty || limit <= 0) return const [];
    final f = foldDiacritics(p);
    final rows = await _select(
        'SELECT DISTINCT lemma FROM user_entry WHERE folded_lemma >= ? '
        'AND folded_lemma < ?'
        '${sourceLanguage == null ? '' : ' AND language_code = ?'}',
        [f, '$f\uffff', if (sourceLanguage != null) sourceLanguage.tag]);
    final lemmas = [for (final r in rows) r.read<String>('lemma')]
      ..sort((a, b) {
        final byLength = a.length.compareTo(b.length);
        return byLength != 0 ? byLength : a.compareTo(b);
      });
    return lemmas.length <= limit ? lemmas : lemmas.sublist(0, limit);
  }

  /// "Has a translation into [target]" for the User_Entry aliased `e`.
  static const _hasTarget = ' AND EXISTS (SELECT 1 FROM user_translation ft '
      'JOIN user_sense fs ON fs.id = ft.word_sense_id '
      'WHERE fs.lexeme_id = e.id AND ft.target_language_code = ?)';

  Future<List<SearchResult>> _headwords(String q, String folded,
      LanguageCode? source, LanguageCode? target, int limit) async {
    final rows = await _select(
        'SELECT e.id, e.lemma, e.folded_lemma, e.language_code, '
        '(SELECT s.definition_text FROM user_sense s WHERE s.lexeme_id = e.id '
        'ORDER BY s.sense_order, s.id LIMIT 1) AS gloss '
        'FROM user_entry e WHERE e.folded_lemma >= ? AND e.folded_lemma < ?'
        '${source == null ? '' : ' AND e.language_code = ?'}'
        '${target == null ? '' : _hasTarget}',
        [
          folded,
          '$folded\uffff',
          if (source != null) source.tag,
          if (target != null) target.tag,
        ]);
    final qLower = q.toLowerCase();
    return [
      for (final r in rows)
        () {
          final lemma = r.read<String>('lemma');
          final lemmaLower = lemma.toLowerCase();
          final kind = r.read<String>('folded_lemma') == folded
              ? (lemmaLower == qLower ? MatchKind.exact : MatchKind.exactFolded)
              : (lemmaLower.startsWith(qLower)
                  ? MatchKind.prefix
                  : MatchKind.prefixFolded);
          final id = StableId(r.read<String>('id'));
          return SearchResult(
            entityType: SearchEntityType.lexeme,
            matchedField: MatchedField.headword,
            matchKind: kind,
            stableId: id,
            lexemeId: id,
            headword: lemma,
            gloss: _short(r.readNullable<String>('gloss')),
            languageCode: LanguageCode(r.read<String>('language_code')),
          );
        }(),
    ];
  }

  /// The Lexeme a sense belongs to, as (id, lemma, language): a User_Entry,
  /// the host snapshot of a User_Sense on a dataset Lexeme, or a dataset
  /// sense resolved through the pack repositories.
  Future<(StableId, String, LanguageCode)?> _owner(StableId senseId) async {
    if (UserContentIds.isUserContent(senseId)) {
      final rows = await _select(
          'SELECT s.lexeme_id, coalesce(e.lemma, s.host_headword_snapshot) '
          'AS lemma, coalesce(e.language_code, s.host_language_code) AS lang '
          'FROM user_sense s LEFT JOIN user_entry e ON e.id = s.lexeme_id '
          'WHERE s.id = ?',
          [senseId.value]);
      if (rows.isEmpty) return null;
      final r = rows.single;
      final lemma = r.readNullable<String>('lemma');
      final lang = r.readNullable<String>('lang');
      if (lemma == null || lang == null) return null;
      return (StableId(r.read<String>('lexeme_id')), lemma, LanguageCode(lang));
    }
    final sense = await _hostSenses?.getById(senseId);
    if (sense == null) return null;
    final lexeme = await _hostLexemes?.getById(sense.lexemeId);
    if (lexeme == null) return null;
    return (lexeme.id, lexeme.lemma, lexeme.languageCode);
  }

  Future<List<SearchResult>> _translations(String q, String folded,
      LanguageCode? source, LanguageCode? target, int limit) async {
    if (_tokens(folded).isEmpty) return const [];
    final rows = await _select(
        "SELECT word_sense_id, target_text FROM user_translation "
        "WHERE folded_target_text LIKE ? ESCAPE '\\'"
        '${target == null ? '' : ' AND target_language_code = ?'} '
        'ORDER BY length(target_text), target_text, id',
        ['%${_escape(folded)}%', if (target != null) target.tag]);
    final qLower = q.toLowerCase();
    final out = <SearchResult>[];
    for (final r in rows) {
      final owner = await _owner(StableId(r.read<String>('word_sense_id')));
      if (owner == null) continue;
      final (lexemeId, lemma, language) = owner;
      if (source != null && language != source) continue;
      final text = r.read<String>('target_text');
      out.add(SearchResult(
        entityType: SearchEntityType.lexeme,
        matchedField: MatchedField.translation,
        matchKind: text.toLowerCase().contains(qLower)
            ? MatchKind.text
            : MatchKind.textFolded,
        stableId: lexemeId,
        lexemeId: lexemeId,
        headword: lemma,
        gloss: _short(text),
        languageCode: language,
      ));
      if (out.length >= limit) break;
    }
    return out;
  }

  Future<List<SearchResult>> _definitions(String q, LanguageCode? source,
      LanguageCode? target, int limit) async {
    final tokens = _tokens(q.toLowerCase());
    if (tokens.isEmpty) return const [];
    final rows = await _select(
        "SELECT id, definition_text FROM user_sense WHERE "
        "${[for (final _ in tokens) "lower(definition_text) LIKE ? ESCAPE '\\'"].join(' AND ')} "
        'ORDER BY length(definition_text), id',
        [for (final t in tokens) '%${_escape(t)}%']);
    final out = <SearchResult>[];
    for (final r in rows) {
      final id = StableId(r.read<String>('id'));
      // SQLite lower() folds ASCII only; check the words again in Dart.
      final text = r.read<String>('definition_text');
      final lower = text.toLowerCase();
      if (!tokens.every(lower.contains)) continue;
      final owner = await _owner(id);
      if (owner == null) continue;
      final (lexemeId, lemma, language) = owner;
      if (source != null && language != source) continue;
      if (target != null &&
          UserContentIds.isUserContent(lexemeId) &&
          (await _select(
                  'SELECT 1 FROM user_translation ft JOIN user_sense fs '
                  'ON fs.id = ft.word_sense_id WHERE fs.lexeme_id = ? '
                  'AND ft.target_language_code = ? LIMIT 1',
                  [lexemeId.value, target.tag]))
              .isEmpty) {
        continue;
      }
      out.add(SearchResult(
        entityType: SearchEntityType.wordSense,
        matchedField: MatchedField.definition,
        matchKind: MatchKind.text,
        stableId: id,
        lexemeId: lexemeId,
        headword: lemma,
        gloss: _short(text),
        languageCode: language,
      ));
      if (out.length >= limit) break;
    }
    return out;
  }

  static List<String> _tokens(String text) =>
      [for (final m in _wordChars.allMatches(text)) m.group(0)!];

  static String _escape(String s) => s
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  static String _short(String? text) {
    if (text == null) return '';
    return text.length <= _glossMax
        ? text
        : '${text.substring(0, _glossMax - 1)}…';
  }

  Future<List<QueryRow>> _select(String sql, List<Object> vars) => _db
      .customSelect(sql, variables: [for (final v in vars) Variable(v)]).get();
}
