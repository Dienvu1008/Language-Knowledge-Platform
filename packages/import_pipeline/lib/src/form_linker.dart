import 'dart:convert';

import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'identifiers.dart';

/// Counts reported by [FormLinker.run].
final class FormStats {
  const FormStats({
    required this.forms,
    required this.formOfResolved,
    required this.formOfUnresolved,
  });

  /// `lexeme_form` rows written.
  final int forms;

  /// Form-of links whose target lemma was found.
  final int formOfResolved;

  /// Form-of links whose target lemma is not in the release.
  final int formOfUnresolved;
}

/// Writes `lexeme_form` rows (vocabulary-selection Requirement 4) after every
/// record is in the release tables and lexemes are merged, so forms point at
/// final lexeme identifiers (the same place as `ExampleLinker`, PM-1 D1).
///
/// Input, filled by the publishers with final lexeme ids:
/// - `temp.form_src(lexeme_id, form_text, kind)`: an entry's own inflection
///   table;
/// - `temp.form_of(lexeme_id, target_lemma, kind)`: the entry `lexeme_id` is
///   a form of `target_lemma` (Wiktionary `form_of` / `alt_of`).
///
/// A form-of link adds the entry's lemma as a form of every lexeme of the
/// target lemma in the same language, matched exactly, otherwise after Dart
/// lowercasing. Forms equal to the lexeme's own lemma are dropped, and one
/// row is kept per (lexeme, form text), with the first kind in [kindOrder].
final class FormLinker {
  const FormLinker();

  /// Preference when one form text has several kinds for a lexeme.
  static const kindOrder = [
    'plural',
    'comparative',
    'superlative',
    'inflection',
    'alternativeSpelling',
    'regionalVariant',
    'traditional',
    'romanization',
  ];

  /// Creates the empty input tables.
  static void createTables(sqlite.Database db) {
    db.execute('CREATE TEMP TABLE IF NOT EXISTS form_src (lexeme_id TEXT NOT '
        'NULL, form_text TEXT NOT NULL, kind TEXT NOT NULL)');
    db.execute('CREATE TEMP TABLE IF NOT EXISTS form_of (lexeme_id TEXT NOT '
        'NULL, target_lemma TEXT NOT NULL, kind TEXT NOT NULL)');
  }

  /// Stable_Identifier of the form [formText] of [lexemeId].
  static String formId(String lexemeId, String formText) =>
      stableIdFor('form', 'lexemeForm', '$lexemeId\u0000$formText').value;

  FormStats run(sqlite.Database db) {
    createTables(db);
    final rank = {for (final (i, k) in kindOrder.indexed) k: i};
    db.execute('CREATE TEMP TABLE form_out (lexeme_id TEXT NOT NULL, '
        'form_text TEXT NOT NULL, kind TEXT NOT NULL)');
    // Own inflection tables.
    db.execute('INSERT INTO temp.form_out SELECT s.lexeme_id, s.form_text, '
        's.kind FROM temp.form_src s JOIN main.lexeme x '
        'ON x.stable_id = s.lexeme_id WHERE s.form_text <> x.lemma');

    // Form-of links, exact target lemma first.
    db.execute('CREATE TEMP TABLE form_of_resolved (rid INTEGER PRIMARY KEY)');
    db.execute('INSERT INTO temp.form_out SELECT t.stable_id, f.lemma, o.kind '
        'FROM temp.form_of o JOIN main.lexeme f ON f.stable_id = o.lexeme_id '
        'JOIN main.lexeme t ON t.language_code = f.language_code '
        'AND t.lemma = o.target_lemma WHERE f.lemma <> t.lemma');
    db.execute('INSERT OR IGNORE INTO temp.form_of_resolved SELECT o.rowid '
        'FROM temp.form_of o JOIN main.lexeme f ON f.stable_id = o.lexeme_id '
        'WHERE EXISTS (SELECT 1 FROM main.lexeme t WHERE t.language_code = '
        'f.language_code AND t.lemma = o.target_lemma)');

    // The rest by lowercased lemma (SQLite lower() only folds ASCII).
    final pending = db.select('SELECT o.rowid, o.target_lemma, o.kind, '
        'f.lemma, f.language_code FROM temp.form_of o JOIN main.lexeme f '
        'ON f.stable_id = o.lexeme_id WHERE o.rowid NOT IN '
        '(SELECT rid FROM temp.form_of_resolved) ORDER BY o.rowid');
    var unresolved = 0;
    if (pending.isNotEmpty) {
      final wanted = <String, Set<String>>{};
      for (final r in pending) {
        wanted
            .putIfAbsent(r.columnAt(4) as String, () => {})
            .add((r.columnAt(1) as String).toLowerCase());
      }
      final byLower = <String, List<(String, String)>>{};
      final scan = db.prepare('SELECT stable_id, lemma FROM main.lexeme '
          'WHERE language_code = ? ORDER BY stable_id');
      try {
        for (final lang in wanted.keys.toList()..sort()) {
          final cursor = scan.selectCursor([lang]);
          final keys = wanted[lang]!;
          while (cursor.moveNext()) {
            final row = cursor.current;
            final lemma = row.columnAt(1) as String;
            final lower = lemma.toLowerCase();
            if (!keys.contains(lower)) continue;
            byLower
                .putIfAbsent('$lang\u0000$lower', () => [])
                .add((row.columnAt(0) as String, lemma));
          }
        }
      } finally {
        scan.dispose();
      }
      final ins = db.prepare('INSERT INTO temp.form_out VALUES (?, ?, ?)');
      try {
        for (final r in pending) {
          final targets = byLower['${r.columnAt(4)}\u0000'
              '${(r.columnAt(1) as String).toLowerCase()}'];
          if (targets == null) {
            unresolved++;
            continue;
          }
          final form = r.columnAt(3) as String;
          for (final (id, lemma) in targets) {
            if (lemma != form) ins.execute([id, form, r.columnAt(2)]);
          }
        }
      } finally {
        ins.dispose();
      }
    }
    final resolved =
        (db.select('SELECT count(*) FROM temp.form_of').first.columnAt(0)
                as int) -
            unresolved;

    // One row per (lexeme, form text), with identifiers computed in Dart.
    db.execute('CREATE TEMP TABLE form_final (stable_id TEXT NOT NULL '
        'PRIMARY KEY, lexeme_id TEXT NOT NULL, form_text TEXT NOT NULL, '
        'kind TEXT NOT NULL) WITHOUT ROWID');
    final groups = db.prepare('SELECT lexeme_id, form_text, '
        "group_concat(kind, '\u0001') FROM temp.form_out "
        'GROUP BY lexeme_id, form_text ORDER BY lexeme_id, form_text');
    final insFinal =
        db.prepare('INSERT INTO temp.form_final VALUES (?, ?, ?, ?)');
    try {
      final cursor = groups.selectCursor();
      while (cursor.moveNext()) {
        final row = cursor.current;
        final lexemeId = row.columnAt(0) as String;
        final text = row.columnAt(1) as String;
        if (text.trim().isEmpty) continue;
        final kinds = (row.columnAt(2) as String).split('\u0001')
          ..sort((a, b) =>
              (rank[a] ?? kindOrder.length).compareTo(rank[b] ?? kindOrder.length));
        insFinal.execute([formId(lexemeId, text), lexemeId, text, kinds.first]);
      }
    } finally {
      groups.dispose();
      insFinal.dispose();
    }
    db.execute('INSERT OR IGNORE INTO main.lexeme_form (stable_id, lexeme_id, '
        'form_text, kind) SELECT stable_id, lexeme_id, form_text, kind '
        'FROM temp.form_final ORDER BY stable_id');
    final forms =
        db.select('SELECT count(*) FROM main.lexeme_form').first.columnAt(0)
            as int;
    for (final t in ['form_final', 'form_out', 'form_of_resolved']) {
      db.execute('DROP TABLE temp.$t');
    }
    return FormStats(
        forms: forms, formOfResolved: resolved, formOfUnresolved: unresolved);
  }
}

/// File name of the build-time metadata written next to a release.
const releaseMetadataFileName = 'release_metadata.sqlite';

/// Passes the pipeline-only fields of a lexeme record [r] with id
/// [lexemeId] (`forms`, `formOf`, `formOfOnly`, `properNoun`, `tags`, set by
/// the Kaikki adapter) to the publisher's insert functions: [form] and
/// [formOf] take `(lexemeId, text, kind)`, [meta] takes
/// `(lexemeId, formOfOnly, properNoun, tagsJson)`. Lexemes without any of
/// them add nothing.
void addLexemeExtras(
  Map<String, Object?> f,
  String lexemeId, {
  required void Function(List<Object?>) form,
  required void Function(List<Object?>) formOf,
  required void Function(List<Object?>) meta,
  void Function(List<Object?>)? audio,
}) {
  // [audio] takes `(lexemeId, file, region, rank)` (pm-2-audio D4).
  if (audio != null) {
    for (final (i, pair) in ((f['audio'] as List?) ?? const []).indexed) {
      final p = pair as List;
      audio([lexemeId, p[0], p[1], i]);
    }
  }
  for (final pair in (f['forms'] as List?) ?? const []) {
    final p = pair as List;
    form([lexemeId, p[0], p[1]]);
  }
  for (final pair in (f['formOf'] as List?) ?? const []) {
    final p = pair as List;
    formOf([lexemeId, p[0], p[1]]);
  }
  final formOfOnly = f['formOfOnly'] == true;
  final properNoun = f['properNoun'] == true;
  final tags = (f['senseTags'] as List?) ?? const [];
  if (formOfOnly || properNoun || tags.isNotEmpty) {
    meta([lexemeId, formOfOnly ? 1 : 0, properNoun ? 1 : 0, jsonEncode(tags)]);
  }
}

/// Lexeme flags and tags used only to select vocabulary
/// (vocabulary-selection D2). Publishers fill
/// `temp.lexeme_meta_src(lexeme_id, form_of_only, proper_noun, tags)` with
/// final lexeme ids, `tags` a JSON array of per-sense tag arrays;
/// [writeReleaseMetadata] merges the rows of each lexeme (form-of-only only
/// if every contributor is, the sense lists concatenated and sorted) into
/// `release_metadata.sqlite`.
void createMetadataTable(sqlite.Database db) {
  db.execute('CREATE TEMP TABLE IF NOT EXISTS lexeme_meta_src (lexeme_id TEXT '
      'NOT NULL, form_of_only INTEGER NOT NULL, proper_noun INTEGER NOT NULL, '
      'tags TEXT NOT NULL)');
  // Commons recordings per lexeme (pm-2-audio D4); `rank` is the order in
  // the entry, `source_rank` the source's position in the run.
  db.execute('CREATE TEMP TABLE IF NOT EXISTS lexeme_audio_src (lexeme_id '
      'TEXT NOT NULL, file TEXT NOT NULL, region TEXT NOT NULL, rank INTEGER '
      'NOT NULL, source_rank INTEGER NOT NULL DEFAULT 0)');
}

/// Writes `release_metadata.sqlite` at [path] from `temp.lexeme_meta_src` of
/// [db], for the lexemes present in `main.lexeme`. Returns the row count.
int writeReleaseMetadata(sqlite.Database db, String path) {
  createMetadataTable(db);
  final out = sqlite.sqlite3.open(path);
  var n = 0;
  try {
    out.execute('PRAGMA journal_mode = OFF');
    out.execute('PRAGMA synchronous = OFF');
    out.execute('DROP TABLE IF EXISTS lexeme_meta');
    out.execute('CREATE TABLE lexeme_meta (lexeme_id TEXT NOT NULL PRIMARY '
        'KEY, form_of_only INTEGER NOT NULL, proper_noun INTEGER NOT NULL, '
        'tags TEXT NOT NULL) WITHOUT ROWID');
    out.execute('BEGIN');
    final ins = out.prepare('INSERT INTO lexeme_meta VALUES (?, ?, ?, ?)');
    final rows = db.prepare('SELECT s.lexeme_id, min(s.form_of_only), '
        "max(s.proper_noun), group_concat(s.tags, '\u0001') "
        'FROM temp.lexeme_meta_src s WHERE s.lexeme_id IN '
        '(SELECT stable_id FROM main.lexeme) GROUP BY s.lexeme_id '
        'ORDER BY s.lexeme_id');
    try {
      final cursor = rows.selectCursor();
      while (cursor.moveNext()) {
        final r = cursor.current;
        // Per-sense tag lists of every contributor, in a fixed order.
        final tags = [
          for (final json in (r.columnAt(3) as String).split('\u0001'))
            for (final t in jsonDecode(json) as List)
              [for (final x in t as List) x as String],
        ]..sort((a, b) => a.join('\u0000').compareTo(b.join('\u0000')));
        ins.execute([r.columnAt(0), r.columnAt(1), r.columnAt(2), jsonEncode(tags)]);
        n++;
      }
    } finally {
      rows.dispose();
      ins.dispose();
    }
    // Recordings: one row per lexeme and file, first occurrence wins
    // (sources in run order, then entry order).
    out.execute('DROP TABLE IF EXISTS lexeme_audio');
    out.execute('CREATE TABLE lexeme_audio (lexeme_id TEXT NOT NULL, '
        'file TEXT NOT NULL, region TEXT NOT NULL, rank INTEGER NOT NULL, '
        'PRIMARY KEY (lexeme_id, file)) WITHOUT ROWID');
    final audio = out.prepare('INSERT INTO lexeme_audio VALUES (?, ?, ?, ?)');
    final audioRows = db.prepare('SELECT lexeme_id, file, min(region), '
        'row_number() OVER (PARTITION BY lexeme_id ORDER BY min(source_rank), '
        'min(rank), file) - 1 FROM temp.lexeme_audio_src '
        'WHERE lexeme_id IN (SELECT stable_id FROM main.lexeme) '
        'GROUP BY lexeme_id, file ORDER BY lexeme_id, 4');
    try {
      final cursor = audioRows.selectCursor();
      while (cursor.moveNext()) {
        final r = cursor.current;
        audio.execute([r.columnAt(0), r.columnAt(1), r.columnAt(2), r.columnAt(3)]);
      }
    } finally {
      audioRows.dispose();
      audio.dispose();
    }
    out.execute('COMMIT');
    out.execute('PRAGMA journal_mode = DELETE');
    out.execute('VACUUM');
  } finally {
    out.dispose();
  }
  return n;
}

/// Deletes `source_record` rows that no row of the release references
/// (vocabulary-selection Requirement 5.1), and returns how many.
int deleteUnreferencedSourceRecords(sqlite.Database db) {
  final before =
      db.select('SELECT count(*) FROM main.source_record').first.columnAt(0)
          as int;
  db.execute('DELETE FROM main.source_record WHERE id NOT IN ('
      'SELECT source_record_id FROM main.lexeme '
      'UNION SELECT source_record_id FROM main.word_sense '
      'UNION SELECT source_record_id FROM main.translation '
      'UNION SELECT source_record_id FROM main.pronunciation '
      'UNION SELECT source_record_id FROM main.example_sentence '
      'UNION SELECT source_record_id FROM main.word_relation)');
  final after =
      db.select('SELECT count(*) FROM main.source_record').first.columnAt(0)
          as int;
  return before - after;
}
