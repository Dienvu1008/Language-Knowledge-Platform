import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Counts reported by [ExampleLinker.run].
final class LinkStats {
  const LinkStats({
    required this.corpusSentences,
    required this.linkedSentences,
    required this.droppedSentences,
    required this.links,
    required this.translations,
  });

  final int corpusSentences;
  final int linkedSentences;
  final int droppedSentences;
  final int links;
  final int translations;
}

/// One match found in a sentence: [length] tokens starting at [start],
/// resolved to [lexemeIds]. [exact] is false when it matched only after
/// lowercasing.
final class TokenMatch {
  const TokenMatch(this.start, this.length, this.lexemeIds, {this.exact = true});

  final int start;
  final int length;
  final List<String> lexemeIds;
  final bool exact;

  @override
  String toString() => 'TokenMatch($start+$length, $lexemeIds, exact=$exact)';
}

/// Looks up lexeme identifiers for an n-gram text. With [exact] the text is
/// compared to lemmas as they are; otherwise to lemmas lowercased by Dart.
typedef LemmaLookup = List<String> Function(String text, {required bool exact});

/// Greedy longest match over [tokens] (PM-1 Requirement 3.2, 3.3). From each
/// position, n-grams of [maxNgram] down to 1 tokens, joined by single spaces,
/// are looked up exactly first and lowercased second; the first hit is taken
/// and its tokens are consumed. Unmatched tokens are skipped.
List<TokenMatch> longestMatches(List<String> tokens, LemmaLookup lookup,
    {int maxNgram = 6}) {
  final out = <TokenMatch>[];
  var i = 0;
  while (i < tokens.length) {
    TokenMatch? hit;
    for (var n = maxNgram < tokens.length - i ? maxNgram : tokens.length - i;
        n >= 1;
        n--) {
      final text = tokens.sublist(i, i + n).join(' ');
      final exact = lookup(text, exact: true);
      if (exact.isNotEmpty) {
        hit = TokenMatch(i, n, exact);
        break;
      }
      final folded = lookup(text.toLowerCase(), exact: false);
      if (folded.isNotEmpty) {
        hit = TokenMatch(i, n, folded, exact: false);
        break;
      }
    }
    if (hit == null) {
      i++;
    } else {
      out.add(hit);
      i += hit.length;
    }
  }
  return out;
}

/// Links corpus sentences to lexemes in a release database (PM-1 Requirement
/// 3). Runs after every record is in the release tables and lexemes are
/// merged, so links point at final lexeme identifiers.
///
/// Input: `temp.corpus(example_id, corpus_order)` lists the corpus sentences,
/// which are `example_sentence` rows without sense or lexeme link. Output:
/// `example_link` rows (at most [sentenceCap] per lexeme and source), and the
/// corpus sentences without any link deleted together with their source
/// records and translations.
final class ExampleLinker {
  ExampleLinker({
    this.sentenceCap = 5,
    this.maxNgram = 6,
    this.tokenizer = const DefaultUnicodeStrategy(),
  }) {
    if (sentenceCap < 1) {
      throw ArgumentError.value(sentenceCap, 'sentenceCap', 'must be at least 1');
    }
    if (maxNgram < 1) {
      throw ArgumentError.value(maxNgram, 'maxNgram', 'must be at least 1');
    }
  }

  final int sentenceCap;
  final int maxNgram;
  final LanguageStrategy tokenizer;

  /// Creates the empty `temp.corpus` table that publishers fill.
  static void createCorpusTable(sqlite.Database db) {
    db.execute('CREATE TEMP TABLE IF NOT EXISTS corpus (example_id TEXT NOT '
        'NULL PRIMARY KEY, corpus_order INTEGER NOT NULL) WITHOUT ROWID');
  }

  LinkStats run(sqlite.Database db) {
    createCorpusTable(db);
    final corpus = db.select(
        'SELECT e.stable_id, e.sentence_text, e.language_code, s.source_name, '
        'c.corpus_order FROM temp.corpus c '
        'JOIN main.example_sentence e ON e.stable_id = c.example_id '
        'JOIN main.source_record s ON s.id = e.source_record_id '
        'ORDER BY e.stable_id');
    if (corpus.isEmpty) {
      db.execute('DELETE FROM main.example_translation');
      return const LinkStats(
          corpusSentences: 0,
          linkedSentences: 0,
          droppedSentences: 0,
          links: 0,
          translations: 0);
    }

    final languages = {for (final r in corpus) r.columnAt(2) as String};
    db.execute('CREATE TEMP TABLE lexeme_ci (language_code TEXT NOT NULL, '
        'lemma_lc TEXT NOT NULL, stable_id TEXT NOT NULL)');
    final insCi = db.prepare(
        'INSERT INTO temp.lexeme_ci (language_code, lemma_lc, stable_id) '
        'VALUES (?,?,?)');
    final lexemes = db.prepare('SELECT stable_id, lemma FROM main.lexeme '
        'WHERE language_code = ?');
    try {
      for (final lang in languages.toList()..sort()) {
        final cursor = lexemes.selectCursor([lang]);
        while (cursor.moveNext()) {
          final row = cursor.current;
          insCi.execute([
            lang,
            (row.columnAt(1) as String).toLowerCase(),
            row.columnAt(0) as String,
          ]);
        }
      }
    } finally {
      insCi.dispose();
      lexemes.dispose();
    }
    db.execute('CREATE INDEX temp.idx_lexeme_ci ON lexeme_ci '
        '(language_code, lemma_lc, stable_id)');

    db.execute('CREATE TEMP TABLE candidate (lexeme_id TEXT NOT NULL, '
        'example_id TEXT NOT NULL, source_name TEXT NOT NULL, '
        'tokens INTEGER NOT NULL, corpus_order INTEGER NOT NULL, '
        'PRIMARY KEY (lexeme_id, example_id)) WITHOUT ROWID');
    final exactStmt = db.prepare('SELECT stable_id FROM main.lexeme '
        'WHERE language_code = ? AND lemma = ? ORDER BY stable_id');
    // Vocabulary selection Requirement 4.5: an exact form ("ran") counts as
    // a match of its lexemes ("run") when no lemma matches exactly.
    final formStmt = db.prepare('SELECT DISTINCT f.lexeme_id FROM '
        'main.lexeme_form f JOIN main.lexeme x ON x.stable_id = f.lexeme_id '
        'WHERE x.language_code = ? AND f.form_text = ? ORDER BY f.lexeme_id');
    final hasForms =
        db.select('SELECT 1 FROM main.lexeme_form LIMIT 1').isNotEmpty;
    // Lexemes that are only "form of" another lemma ("ran"): a sentence goes
    // to the lemma ("run") through the form instead, since form-of entries
    // are never selected for packs (vocabulary-selection D1).
    final formOfOnly = <String>{
      if (db.select("SELECT 1 FROM sqlite_temp_master WHERE name = "
          "'lexeme_meta_src'").isNotEmpty)
        for (final r in db.select('SELECT lexeme_id FROM '
            'temp.lexeme_meta_src GROUP BY lexeme_id '
            'HAVING min(form_of_only) = 1'))
          r.columnAt(0) as String,
    };
    final ciStmt = db.prepare('SELECT stable_id FROM temp.lexeme_ci '
        'WHERE language_code = ? AND lemma_lc = ? ORDER BY stable_id');
    final insCand = db.prepare('INSERT OR IGNORE INTO temp.candidate '
        '(lexeme_id, example_id, source_name, tokens, corpus_order) '
        'VALUES (?,?,?,?,?)');
    try {
      for (final row in corpus) {
        final exampleId = row.columnAt(0) as String;
        final lang = row.columnAt(2) as String;
        final tokens = [
          for (final t in tokenizer.tokenize(row.columnAt(1) as String)) t.text,
        ];
        List<String> lookup(String text, {required bool exact}) {
          final hits = [
            for (final r in (exact ? exactStmt : ciStmt).select([lang, text]))
              r.columnAt(0) as String,
          ];
          if (!exact || !hasForms) return hits;
          final own = [
            for (final h in hits)
              if (!formOfOnly.contains(h)) h,
          ];
          if (own.isNotEmpty) return own;
          final viaForms = [
            for (final r in formStmt.select([lang, text]))
              r.columnAt(0) as String,
          ];
          return viaForms.isNotEmpty ? viaForms : hits;
        }
        for (final m in longestMatches(tokens, lookup, maxNgram: maxNgram)) {
          for (final lexemeId in m.lexemeIds) {
            insCand.execute([
              lexemeId,
              exampleId,
              row.columnAt(3) as String,
              tokens.length,
              row.columnAt(4) as int,
            ]);
          }
        }
      }
    } finally {
      exactStmt.dispose();
      formStmt.dispose();
      ciStmt.dispose();
      insCand.dispose();
    }

    db.execute('INSERT INTO main.example_link (example_id, lexeme_id, rank) '
        'SELECT example_id, lexeme_id, rn FROM (SELECT example_id, lexeme_id, '
        'row_number() OVER (PARTITION BY lexeme_id, source_name ORDER BY '
        '(tokens BETWEEN 4 AND 20) DESC, tokens, corpus_order, example_id) '
        'AS rn FROM temp.candidate) WHERE rn <= ? '
        'ORDER BY lexeme_id, example_id',
        [sentenceCap]);

    const unlinked = 'SELECT c.example_id FROM temp.corpus c WHERE NOT EXISTS '
        '(SELECT 1 FROM main.example_link l WHERE l.example_id = c.example_id)';
    final dropped =
        db.select('SELECT count(*) FROM ($unlinked)').first.columnAt(0) as int;
    db.execute('DELETE FROM main.source_record WHERE id IN (SELECT '
        'e.source_record_id FROM main.example_sentence e WHERE e.stable_id IN '
        '($unlinked))');
    db.execute('DELETE FROM main.example_sentence WHERE stable_id IN '
        '($unlinked)');
    db.execute('DELETE FROM main.example_translation WHERE example_id NOT IN '
        '(SELECT stable_id FROM main.example_sentence) OR '
        'translation_example_id NOT IN (SELECT stable_id FROM '
        'main.example_sentence)');

    int count(String sql) => db.select(sql).first.columnAt(0) as int;
    final stats = LinkStats(
      corpusSentences: corpus.length,
      linkedSentences: corpus.length - dropped,
      droppedSentences: dropped,
      links: count('SELECT count(*) FROM main.example_link'),
      translations: count('SELECT count(*) FROM main.example_translation'),
    );
    db.execute('DROP TABLE temp.candidate');
    db.execute('DROP TABLE temp.lexeme_ci');
    return stats;
  }
}

/// Throws [StateError] when the release has a dangling example link or
/// translation, or an example sentence attached to nothing (PM-1
/// Requirement 5.6).
void checkReleaseIntegrity(sqlite.Database db) {
  int count(String sql) => db.select(sql).first.columnAt(0) as int;
  final problems = <String, int>{
    'example_link rows without their example':
        count('SELECT count(*) FROM main.example_link l WHERE NOT EXISTS '
            '(SELECT 1 FROM main.example_sentence e '
            'WHERE e.stable_id = l.example_id)'),
    'example_link rows without their lexeme':
        count('SELECT count(*) FROM main.example_link l WHERE NOT EXISTS '
            '(SELECT 1 FROM main.lexeme x WHERE x.stable_id = l.lexeme_id)'),
    'example_translation rows with a missing sentence': count(
        'SELECT count(*) FROM main.example_translation t WHERE NOT EXISTS '
        '(SELECT 1 FROM main.example_sentence e WHERE e.stable_id = '
        't.example_id) OR NOT EXISTS (SELECT 1 FROM main.example_sentence e '
        'WHERE e.stable_id = t.translation_example_id)'),
    'example sentences attached to no sense, lexeme or link': count(
        'SELECT count(*) FROM main.example_sentence e WHERE '
        'e.word_sense_id IS NULL AND e.lexeme_id IS NULL AND NOT EXISTS '
        '(SELECT 1 FROM main.example_link l WHERE l.example_id = e.stable_id)'),
  };
  final failed = {
    for (final e in problems.entries)
      if (e.value > 0) e.key: e.value,
  };
  if (failed.isNotEmpty) {
    throw StateError('Release integrity check failed: '
        '${failed.entries.map((e) => '${e.value} ${e.key}').join('; ')}');
  }
}
