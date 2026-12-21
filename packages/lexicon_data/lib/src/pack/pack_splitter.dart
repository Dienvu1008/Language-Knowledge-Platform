import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../knowledge/knowledge_database.dart' show KnowledgeDatabase;
import 'pack_info.dart';
import 'pack_source.dart';

/// Creates an empty Knowledge_Database schema in [file] (Drift creates it
/// and sets `user_version` on first open).
Future<void> _createSchema(File file) async {
  // No fsync per statement: the file is rebuilt by VACUUM and hashed before
  // anyone reads it, and synchronous does not change the file's bytes.
  final db = KnowledgeDatabase(NativeDatabase(file,
      setup: (raw) => raw.execute('PRAGMA synchronous = OFF')));
  try {
    await db.customSelect('SELECT 1').get();
  } finally {
    await db.close();
  }
}

/// Inputs of [splitRelease] (language-packs Requirement 2.1).
final class SplitConfig {
  SplitConfig({
    required this.release,
    required this.outputDirectory,
    required this.version,
    this.tierAssignment,
    this.defaultTier = PackTier.ext,
    this.sources = const {},
    this.wordFrequencies,
  }) {
    if (defaultTier != null &&
        defaultTier != PackTier.core &&
        defaultTier != PackTier.ext) {
      throw ArgumentError.value(
          defaultTier, 'defaultTier', 'must be core, ext or null (none)');
    }
  }

  /// Selection sources (vocabulary-selection Requirement 1.2), listed in
  /// the catalog of every pack of their language: language code -> list of
  /// `{kind, files, license, attribution}`.
  final Map<String, List<Object?>> sources;

  /// The full release file (read only).
  final File release;
  final Directory outputDirectory;

  /// Pack version written to `pack_info` and the catalog.
  final String version;

  /// `<lexeme stable id>\t<core|ext|none>` lines. A language with at least
  /// one `core` lexeme is split into `core` and `ext`, the lexemes not
  /// listed going to [defaultTier]. Every other language gets one `full`
  /// pack. Lexemes in `none` are in no pack (vocabulary-selection
  /// Requirement 3).
  final File? tierAssignment;

  /// Tier of unlisted lexemes; null means `none`.
  final PackTier? defaultTier;

  /// `<language>\t<word>\t<zipf>` lines (chinese-language D5), written by
  /// the selection for segmented languages. Each pack of a listed language
  /// gets a `word_frequency` table with every lemma and Traditional
  /// spelling of its lexemes, the Zipf value taken from this file (NULL
  /// when the file has none).
  final File? wordFrequencies;
}

/// Reads [file] (see [SplitConfig.wordFrequencies]) into the temp table
/// `wf` of [db]; returns the languages it lists.
Future<Set<String>> _loadWordFrequencies(sqlite.Database db, File file) async {
  db.execute('CREATE TEMP TABLE wf (language_code TEXT NOT NULL, '
      'word TEXT NOT NULL, zipf REAL NOT NULL, '
      'PRIMARY KEY (language_code, word)) WITHOUT ROWID');
  final languages = <String>{};
  final ins = db.prepare('INSERT OR REPLACE INTO temp.wf VALUES (?, ?, ?)');
  try {
    db.execute('BEGIN');
    var lineNo = 0;
    await for (final line in file
        .openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      lineNo++;
      if (line.isEmpty || line.startsWith('#')) continue;
      final parts = line.split('\t');
      final zipf = parts.length == 3 ? double.tryParse(parts[2]) : null;
      if (zipf == null || parts[0].isEmpty || parts[1].isEmpty) {
        throw FormatException(
            'Word frequencies line $lineNo: expected '
            '"<language>\\t<word>\\t<zipf>"',
            line);
      }
      languages.add(parts[0]);
      ins.execute([parts[0], parts[1], zipf]);
    }
    db.execute('COMMIT');
  } finally {
    ins.close();
  }
  return languages;
}

/// Writes `p.word_frequency` for [lang] (pack format 5): the pack's lemmas
/// and Traditional spellings with their Zipf values from `temp.wf`.
void _writeWordFrequencies(sqlite.Database db, String lang) {
  db.execute('CREATE TABLE p.word_frequency (language_code TEXT NOT NULL, '
      'word TEXT NOT NULL, zipf REAL, PRIMARY KEY (language_code, word)) '
      'WITHOUT ROWID');
  db.execute('INSERT INTO p.word_frequency SELECT ?, w.word, '
      '(SELECT f.zipf FROM temp.wf f WHERE f.language_code = ? '
      'AND f.word = w.word) FROM (SELECT lemma AS word FROM p.lexeme '
      "UNION SELECT form_text FROM p.lexeme_form WHERE kind = 'traditional') w "
      'ORDER BY w.word', [lang, lang]);
}

/// A Hard_Reference that does not resolve within its pack and dependencies.
final class ReferenceViolation {
  const ReferenceViolation(this.packId, this.reference, this.count,
      {required this.example});

  final String packId;

  /// `table.column -> table`, or `lexeme.language_code` for a lexeme of
  /// another language.
  final String reference;
  final int count;

  /// One offending row id.
  final String example;

  @override
  String toString() => '$packId: $count x $reference (e.g. $example)';
}

/// One pack written by [splitRelease].
final class SplitPack {
  const SplitPack(this.info, this.file, this.manifest);

  final PackInfo info;
  final File file;

  /// The pack's catalog entry (also the core of its manifest file).
  final Map<String, Object?> manifest;
}

final class SplitResult {
  const SplitResult({
    required this.packs,
    required this.violations,
    required this.catalogFile,
    required this.unknownTierIds,
  });

  final List<SplitPack> packs;
  final List<ReferenceViolation> violations;

  /// Null when a Hard_Reference check failed (Requirement 2.5).
  final File? catalogFile;

  /// Ids in the Tier_Assignment that are not lexemes of the release.
  final int unknownTierIds;

  bool get ok => violations.isEmpty;
}

/// Tables a pack copies, in copy order. Each entry is the table and the
/// `WHERE` clause over the source alias `s` that selects the pack's rows.
/// Temp tables `lex`, `sense` and `form` hold the pack's lexeme, sense and
/// form ids; `p` is the pack being written.
const _copyRules = <(String, String)>[
  ('lexeme', 's.stable_id IN temp.lex'),
  ('lexeme_form', 's.lexeme_id IN temp.lex'),
  ('word_sense', 's.lexeme_id IN temp.lex'),
  (
    'translation',
    's.word_sense_id IN temp.sense OR '
        '(s.word_sense_id IS NULL AND s.lexeme_id IN temp.lex)'
  ),
  (
    'pronunciation',
    's.lexeme_id IN temp.lex OR s.lexeme_form_id IN temp.form'
  ),
  // Own examples, then each corpus sentence linked to a lexeme of the pack
  // (an identical copy in every such pack, decision D3).
  (
    'example_sentence',
    's.word_sense_id IN temp.sense OR s.lexeme_id IN temp.lex OR '
        's.stable_id IN (SELECT example_id FROM src.example_link '
        'WHERE lexeme_id IN temp.lex)'
  ),
  ('example_link', 's.lexeme_id IN temp.lex'),
  // The translation target may be in another pack (a Soft_Reference).
  (
    'example_translation',
    's.example_id IN (SELECT stable_id FROM p.example_sentence)'
  ),
  ('word_relation', 's.from_lexeme_id IN temp.lex'),
  ('grammar_link', 's.word_sense_id IN temp.sense'),
  (
    'media_link',
    's.entity_stable_id IN temp.lex OR s.entity_stable_id IN temp.sense'
  ),
  (
    'media_asset',
    's.id IN (SELECT media_asset_id FROM p.media_link)'
  ),
  (
    'source_record',
    's.id IN (SELECT source_record_id FROM p.lexeme '
        'UNION SELECT source_record_id FROM p.word_sense '
        'UNION SELECT source_record_id FROM p.translation '
        'UNION SELECT source_record_id FROM p.pronunciation '
        'UNION SELECT source_record_id FROM p.example_sentence '
        'UNION SELECT source_record_id FROM p.word_relation)'
  ),
  // Reference tables: every pack holds all of them.
  ('language', '1'),
  ('dataset_release', '1'),
  (
    'id_remap',
    'EXISTS (SELECT 1 FROM p.lexeme x WHERE x.stable_id = s.new_stable_id) '
        'OR EXISTS (SELECT 1 FROM p.word_sense x WHERE x.stable_id = s.new_stable_id) '
        'OR EXISTS (SELECT 1 FROM p.lexeme_form x WHERE x.stable_id = s.new_stable_id) '
        'OR EXISTS (SELECT 1 FROM p.translation x WHERE x.stable_id = s.new_stable_id) '
        'OR EXISTS (SELECT 1 FROM p.pronunciation x WHERE x.stable_id = s.new_stable_id) '
        'OR EXISTS (SELECT 1 FROM p.example_sentence x WHERE x.stable_id = s.new_stable_id) '
        'OR EXISTS (SELECT 1 FROM p.word_relation x WHERE x.stable_id = s.new_stable_id)'
  ),
];

/// Primary key (sort order) of each copied table.
const _orderBy = {
  'example_link': 'lexeme_id, example_id',
  'example_translation': 'example_id, translation_example_id',
  'grammar_link': 'word_sense_id, grammar_rule_id',
  'media_link': 'entity_stable_id, media_asset_id',
  'media_asset': 'id',
  'source_record': 'id',
  'language': 'code',
  'dataset_release': 'version',
  'id_remap': 'old_stable_id',
};

/// Hard_References of a pack: (table, column, target table, target column).
/// Every record is copied into the pack of its owner, so each of them must
/// resolve within the pack itself, which also satisfies Requirement 1.5
/// (the pack or its dependencies). `word_relation.to_lexeme_id` and
/// `example_translation.translation_example_id` may point into another pack
/// (Soft_References) and are not checked.
const _hardReferences = <(String, String, String, String)>[
  ('lexeme', 'source_record_id', 'source_record', 'id'),
  ('lexeme_form', 'lexeme_id', 'lexeme', 'stable_id'),
  ('word_sense', 'lexeme_id', 'lexeme', 'stable_id'),
  ('word_sense', 'source_record_id', 'source_record', 'id'),
  ('translation', 'word_sense_id', 'word_sense', 'stable_id'),
  ('translation', 'lexeme_id', 'lexeme', 'stable_id'),
  ('translation', 'source_record_id', 'source_record', 'id'),
  ('pronunciation', 'lexeme_id', 'lexeme', 'stable_id'),
  ('pronunciation', 'lexeme_form_id', 'lexeme_form', 'stable_id'),
  ('pronunciation', 'source_record_id', 'source_record', 'id'),
  ('example_sentence', 'word_sense_id', 'word_sense', 'stable_id'),
  ('example_sentence', 'lexeme_id', 'lexeme', 'stable_id'),
  ('example_sentence', 'source_record_id', 'source_record', 'id'),
  ('example_link', 'example_id', 'example_sentence', 'stable_id'),
  ('example_link', 'lexeme_id', 'lexeme', 'stable_id'),
  ('example_translation', 'example_id', 'example_sentence', 'stable_id'),
  ('word_relation', 'from_lexeme_id', 'lexeme', 'stable_id'),
  ('word_relation', 'source_record_id', 'source_record', 'id'),
  ('grammar_link', 'word_sense_id', 'word_sense', 'stable_id'),
  ('media_link', 'media_asset_id', 'media_asset', 'id'),
  ('id_remap', 'dataset_release_version', 'dataset_release', 'version'),
];

/// Counted tables and their manifest keys.
const _countKeys = {
  'lexeme': 'lexeme',
  'lexeme_form': 'lexemeForm',
  'word_sense': 'wordSense',
  'translation': 'translation',
  'pronunciation': 'pronunciation',
  'example_sentence': 'exampleSentence',
  'example_link': 'exampleLink',
  'example_translation': 'exampleTranslation',
  'word_relation': 'wordRelation',
  'source_record': 'sourceRecord',
  'language': 'language',
  'id_remap': 'idRemap',
};

String _safe(String v) => v.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

/// File name of a pack database.
String packFileName(String packId, String version) =>
    'knowledge_${_safe(packId)}_${_safe(version)}.sqlite';

/// Splits a full release into one pack per (language, tier) and writes
/// `catalog.json` (language-packs Requirement 2). Rows are copied with
/// `INSERT ... SELECT` from the attached release, so memory does not grow
/// with the release size (decision D6). Logs progress to [log].
Future<SplitResult> splitRelease(SplitConfig config,
    {void Function(String)? log}) async {
  if (!config.release.existsSync()) {
    throw FileSystemException('Release not found', config.release.path);
  }
  final out = config.outputDirectory..createSync(recursive: true);
  final sep = Platform.pathSeparator;
  final catalogFile = File('${out.path}${sep}catalog.json');
  if (catalogFile.existsSync()) catalogFile.deleteSync();

  final db = sqlite.sqlite3.open(':memory:', uri: true);
  try {
    final srcUri =
        '${Uri.file(config.release.absolute.path, windows: Platform.isWindows)}'
        '?mode=ro';
    db.execute('ATTACH DATABASE ? AS src', [srcUri]);
    db.execute('PRAGMA temp_store = FILE');
    // Larger page caches; memory stays bounded (256 MiB each).
    db.execute('PRAGMA src.cache_size = -262144');
    db.execute('PRAGMA temp.cache_size = -262144');
    bool srcHas(String table) => db.select(
        "SELECT 1 FROM src.sqlite_master WHERE type = 'table' AND name = ?",
        [table]).isNotEmpty;
    final hasLinks = srcHas('example_link');

    final sourceRelease = switch (db.select(
        'SELECT version FROM src.dataset_release ORDER BY version DESC '
        'LIMIT 1')) {
      final rows when rows.isNotEmpty => rows.first.columnAt(0) as String,
      _ => '',
    };

    // Tier_Assignment.
    db.execute('CREATE TEMP TABLE tier (id TEXT NOT NULL PRIMARY KEY, '
        'tier TEXT NOT NULL) WITHOUT ROWID');
    final tierFile = config.tierAssignment;
    if (tierFile != null) {
      final ins = db.prepare('INSERT OR REPLACE INTO temp.tier VALUES (?, ?)');
      try {
        db.execute('BEGIN');
        var lineNo = 0;
        await for (final line in tierFile
            .openRead()
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
          lineNo++;
          final t = line.trim();
          if (t.isEmpty || t.startsWith('#')) continue;
          final parts = t.split('\t');
          if (parts.length != 2 ||
              (parts[1] != PackTier.core.name &&
                  parts[1] != PackTier.ext.name &&
                  parts[1] != _none)) {
            throw FormatException(
                'Tier_Assignment line $lineNo: expected '
                '"<lexeme id>\\t<core|ext|none>"',
                line);
          }
          ins.execute([parts[0], parts[1]]);
        }
        db.execute('COMMIT');
      } finally {
        ins.close();
      }
    }
    final unknownTierIds = db
        .select('SELECT count(*) FROM temp.tier t WHERE NOT EXISTS '
            '(SELECT 1 FROM src.lexeme l WHERE l.stable_id = t.id)')
        .first
        .columnAt(0) as int;
    final frequencyLanguages = switch (config.wordFrequencies) {
      final f? => await _loadWordFrequencies(db, f),
      null => const <String>{},
    };

    // Languages of the release by index skip-scan.
    final languages = [
      for (final r in db.select('WITH RECURSIVE l(c) AS ('
          'SELECT min(language_code) FROM src.lexeme UNION ALL '
          'SELECT (SELECT min(language_code) FROM src.lexeme '
          'WHERE language_code > c) FROM l WHERE c IS NOT NULL) '
          'SELECT c FROM l WHERE c IS NOT NULL'))
        r.columnAt(0) as String,
    ];

    db.execute('CREATE TEMP TABLE lex (id TEXT NOT NULL PRIMARY KEY) '
        'WITHOUT ROWID');
    db.execute('CREATE TEMP TABLE sense (id TEXT NOT NULL PRIMARY KEY) '
        'WITHOUT ROWID');
    db.execute('CREATE TEMP TABLE form (id TEXT NOT NULL PRIMARY KEY) '
        'WITHOUT ROWID');

    final packs = <SplitPack>[];
    final violations = <ReferenceViolation>[];
    for (final lang in languages) {
      final language = LanguageCode(lang);
      final tiered = db.select(
          "SELECT 1 FROM temp.tier t JOIN src.lexeme l ON l.stable_id = t.id "
          "WHERE t.tier = 'core' AND l.language_code = ? LIMIT 1",
          [lang]).isNotEmpty;
      final tiers =
          tiered ? [PackTier.core, PackTier.ext] : [PackTier.full];
      for (final tier in tiers) {
        final sw = Stopwatch()..start();
        final packId = PackInfo.idOf(language, tier);
        for (final t in ['lex', 'sense', 'form']) {
          db.execute('DELETE FROM temp.$t');
        }
        db.execute(
            'INSERT INTO temp.lex SELECT l.stable_id FROM src.lexeme l '
            'LEFT JOIN temp.tier t ON t.id = l.stable_id '
            'WHERE l.language_code = ? AND ? = '
            'CASE WHEN ? THEN coalesce(t.tier, ?) '
            "WHEN coalesce(t.tier, ?) = 'none' THEN 'none' ELSE 'full' END "
            'ORDER BY l.stable_id',
            [
              lang,
              tier.name,
              tiered ? 1 : 0,
              config.defaultTier?.name ?? _none,
              config.defaultTier?.name ?? _none,
            ]);
        if (db.select('SELECT 1 FROM temp.lex LIMIT 1').isEmpty) {
          log?.call('$packId: no lexemes, not written');
          continue;
        }
        db.execute('INSERT INTO temp.sense SELECT stable_id FROM '
            'src.word_sense WHERE lexeme_id IN temp.lex');
        db.execute('INSERT INTO temp.form SELECT stable_id FROM '
            'src.lexeme_form WHERE lexeme_id IN temp.lex');

        final deps = [
          if (tier == PackTier.ext)
            for (final p in packs)
              if (p.info.packId == PackInfo.idOf(language, PackTier.core))
                p.info.packId,
        ];
        final info = PackInfo(
          packId: packId,
          packVersion: config.version,
          language: language,
          tier: tier,
          dependsOn: deps,
          sourceRelease: sourceRelease,
          formatVersion: KnowledgeDatabase.packFormatVersion,
        );
        final file =
            File('${out.path}$sep${packFileName(packId, config.version)}');
        for (final suffix in ['', '-journal', '-wal', '-shm']) {
          final f = File('${file.path}$suffix');
          if (f.existsSync()) f.deleteSync();
        }
        await _createSchema(file);

        db.execute('ATTACH DATABASE ? AS p', [file.path]);
        var inTransaction = false;
        try {
          db.execute('PRAGMA p.synchronous = OFF');
          db.execute('PRAGMA p.cache_size = -262144');
          db.execute('BEGIN');
          inTransaction = true;
          for (final (table, rule) in _copyRules) {
            if (!srcHas(table)) continue;
            log?.call('$packId: copying $table (${sw.elapsed.inSeconds} s)');
            // A format 1 release has no example_link to follow.
            final where = table == 'example_sentence' && !hasLinks
                ? 's.word_sense_id IN temp.sense OR s.lexeme_id IN temp.lex'
                : rule;
            final cols = [
              for (final r in db.select('PRAGMA p.table_info($table)'))
                r['name'] as String,
            ].join(', ');
            final srcCols = cols
                .split(', ')
                .map((c) => 's.$c')
                .join(', ');
            db.execute('INSERT INTO p.$table ($cols) SELECT $srcCols '
                'FROM src.$table s WHERE $where '
                'ORDER BY ${_orderBy[table] ?? 'stable_id'}');
          }
          compactAttributions(db, schema: 'p');
          if (frequencyLanguages.contains(lang)) {
            log?.call('$packId: word frequencies (${sw.elapsed.inSeconds} s)');
            _writeWordFrequencies(db, lang);
          }
          db.execute('INSERT INTO p.pack_info (pack_id, pack_version, '
              'language_code, tier, depends_on, source_release, '
              'format_version) VALUES (?, ?, ?, ?, ?, ?, ?)', [
            packId,
            config.version,
            lang,
            tier.name,
            jsonEncode(deps),
            sourceRelease,
            KnowledgeDatabase.packFormatVersion,
          ]);
          // FTS and trigram tables from the pack's own rows (Requirement 1.6).
          db.execute('INSERT INTO p.lexeme_fts (stable_id, lemma, '
              'folded_lemma) SELECT stable_id, lemma, folded_lemma '
              'FROM p.lexeme ORDER BY stable_id');
          db.execute('INSERT INTO p.lemma_trigram (stable_id, lemma) '
              'SELECT stable_id, lemma FROM p.lexeme ORDER BY stable_id');
          db.execute('INSERT INTO p.translation_fts (stable_id, target_text, '
              'folded_text) SELECT stable_id, target_text, '
              'folded_target_text FROM p.translation ORDER BY stable_id');
          db.execute('INSERT INTO p.definition_fts (stable_id, '
              'definition_text) SELECT stable_id, definition_text '
              'FROM p.word_sense ORDER BY stable_id');
          db.execute('COMMIT');
          inTransaction = false;
          log?.call('$packId: optimizing FTS (${sw.elapsed.inSeconds} s)');
          for (final fts in [
            'lexeme_fts',
            'translation_fts',
            'definition_fts',
            'lemma_trigram',
          ]) {
            db.execute("INSERT INTO p.$fts($fts) VALUES ('optimize')");
          }

          violations.addAll(_checkReferences(db, packId, lang));
        } finally {
          if (inTransaction) db.execute('ROLLBACK');
          db.execute('DETACH DATABASE p');
        }

        log?.call('$packId: VACUUM and SHA-256 (${sw.elapsed.inSeconds} s)');
        final manifest = await _finishPack(file, info,
            sources: config.sources[lang] ?? const []);
        File('${out.path}$sep${_safe(packId)}_manifest.json')
            .writeAsStringSync(
                '${const JsonEncoder.withIndent('  ').convert({
                  ...manifest,
                  'sourceRelease': sourceRelease,
                  'formatVersion': KnowledgeDatabase.packFormatVersion,
                  'schemaVersion': KnowledgeDatabase.knowledgeSchemaVersion,
                  'checksumAlgorithm': 'sha256',
                })}\n');
        packs.add(SplitPack(info, file, manifest));
        log?.call('$packId: ${manifest['size']} bytes, '
            '${(manifest['counts']! as Map)['lexeme']} lexemes, '
            '${sw.elapsed.inSeconds} s');
      }
    }

    if (violations.isNotEmpty) {
      return SplitResult(
          packs: packs,
          violations: violations,
          catalogFile: null,
          unknownTierIds: unknownTierIds);
    }
    catalogFile.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert({
          'catalogVersion': 1,
          'sourceRelease': sourceRelease,
          'packs': [for (final p in packs) p.manifest],
        })}\n');
    return SplitResult(
        packs: packs,
        violations: const [],
        catalogFile: catalogFile,
        unknownTierIds: unknownTierIds);
  } finally {
    db.close();
  }
}

List<ReferenceViolation> _checkReferences(
    sqlite.Database db, String packId, String lang) {
  final out = <ReferenceViolation>[];
  void report(String reference, String sql, [List<Object?> args = const []]) {
    final rows = db.select('SELECT count(*), min(v) FROM ($sql)', args);
    final n = rows.first.columnAt(0) as int;
    if (n > 0) {
      out.add(ReferenceViolation(packId, reference, n,
          example: '${rows.first.columnAt(1)}'));
    }
  }

  report('lexeme.language_code',
      'SELECT stable_id AS v FROM p.lexeme WHERE language_code <> ?', [lang]);
  for (final (table, col, target, targetCol) in _hardReferences) {
    report(
        '$table.$col -> $target',
        'SELECT r.$col AS v FROM p.$table r WHERE r.$col IS NOT NULL '
            'AND NOT EXISTS (SELECT 1 FROM p.$target x '
            'WHERE x.$targetCol = r.$col)');
  }
  return out;
}

/// The Tier_Assignment value for lexemes in no pack.
const _none = 'none';

/// `VACUUM`s the pack and returns its catalog entry.
Future<Map<String, Object?>> _finishPack(File file, PackInfo info,
    {List<Object?> sources = const []}) async {
  final db = sqlite.sqlite3.open(file.path);
  final Map<String, int> counts;
  final List<String> licenses;
  try {
    db.execute('PRAGMA journal_mode = DELETE');
    db.execute('PRAGMA synchronous = OFF');
    // The pack's own credits (release-readiness R2).
    writePackSources(db, [
      ...await contentSources(sqliteRows(db)),
      ...manifestSources(sources),
    ]);
    db.execute('VACUUM');
    final hasFrequencies = db.select("SELECT 1 FROM sqlite_master WHERE "
        "type = 'table' AND name = 'word_frequency'").isNotEmpty;
    counts = {
      for (final e in ([
        ..._countKeys.entries,
        if (hasFrequencies) const MapEntry('word_frequency', 'wordFrequency'),
      ]..sort((a, b) => a.value.compareTo(b.value))))
        e.value:
            db.select('SELECT count(*) FROM ${e.key}').first.columnAt(0) as int,
    };
    licenses = [
      for (final r in db.select(
          'SELECT DISTINCT license_id FROM source_record ORDER BY 1'))
        r.columnAt(0) as String,
    ];
  } finally {
    db.close();
  }
  final digest = await sha256.bind(file.openRead()).first;
  return {
    'packId': info.packId,
    'version': info.packVersion,
    'language': info.language!.tag,
    'tier': info.tier.name,
    'dependsOn': info.dependsOn,
    'file': file.uri.pathSegments.last,
    'size': file.lengthSync(),
    'sha256': digest.toString(),
    'counts': counts,
    'licenses': licenses,
    if (sources.isNotEmpty) 'sources': sources,
  };
}

/// Columns that group source records sharing one attribution text.
const _attributionKey =
    'source_name, dataset_version, license_id, language_code';

/// Stores each attribution text that every source record of a (source,
/// dataset version, license, language) shares once, in
/// `<schema>.source_attribution`, and empties it in those records (pack
/// format 4, vocabulary-selection D9). Groups with distinct texts (a
/// Tatoeba sentence names its author) keep them per record. Returns the
/// number of records emptied.
int compactAttributions(sqlite.Database db, {String schema = 'main'}) {
  db.execute('CREATE TABLE IF NOT EXISTS $schema.source_attribution ('
      'source_name TEXT NOT NULL, dataset_version TEXT NOT NULL, '
      'license_id TEXT NOT NULL, language_code TEXT NOT NULL, '
      'attribution_text TEXT NOT NULL, PRIMARY KEY (source_name, '
      'dataset_version, license_id, language_code)) WITHOUT ROWID');
  db.execute('INSERT OR REPLACE INTO $schema.source_attribution '
      'SELECT $_attributionKey, min(attribution_text) '
      "FROM $schema.source_record WHERE attribution_text <> '' "
      'GROUP BY $_attributionKey '
      'HAVING count(*) > 1 AND count(DISTINCT attribution_text) = 1');
  db.execute("UPDATE $schema.source_record SET attribution_text = '' "
      'WHERE EXISTS (SELECT 1 FROM $schema.source_attribution a '
      'WHERE a.source_name = source_record.source_name '
      'AND a.dataset_version = source_record.dataset_version '
      'AND a.license_id = source_record.license_id '
      'AND a.language_code = source_record.language_code)');
  return db.updatedRows;
}

/// SQL expression for the attribution text of source record alias [s] in
/// [schema], resolving an empty text through `source_attribution`.
String resolvedAttributionSql(String s, String schema) =>
    "CASE WHEN $s.attribution_text = '' THEN (SELECT a.attribution_text "
    'FROM $schema.source_attribution a WHERE a.source_name = $s.source_name '
    'AND a.dataset_version = $s.dataset_version '
    'AND a.license_id = $s.license_id '
    'AND a.language_code = $s.language_code) '
    'ELSE $s.attribution_text END';

/// Source record ids referenced by any row of the attached release `src`.
const _referencedSources = 'SELECT source_record_id FROM src.lexeme '
    'UNION SELECT source_record_id FROM src.word_sense '
    'UNION SELECT source_record_id FROM src.translation '
    'UNION SELECT source_record_id FROM src.pronunciation '
    'UNION SELECT source_record_id FROM src.example_sentence '
    'UNION SELECT source_record_id FROM src.word_relation';

/// `source_record` rows of [release] that no row points at, counted per
/// `source_name`. Such rows carry no content of their own; the splitter does
/// not copy them into any pack.
Map<String, int> unreferencedSourceRecords(File release) {
  final db = sqlite.sqlite3.open(':memory:', uri: true);
  try {
    db.execute('PRAGMA temp_store = FILE');
    db.execute('ATTACH DATABASE ? AS src', [
      '${Uri.file(release.absolute.path, windows: Platform.isWindows)}'
          '?mode=ro'
    ]);
    return {
      for (final r in db.select(
          'SELECT source_name, count(*) FROM src.source_record '
          'WHERE id NOT IN ($_referencedSources) '
          'GROUP BY source_name ORDER BY source_name'))
        r.columnAt(0) as String: r.columnAt(1) as int,
    };
  } finally {
    db.close();
  }
}

/// Tables compared by [compareSplit]: every release table except the FTS
/// tables (rebuilt per pack) and `pack_info`.
const splitTables = [
  'language',
  'source_record',
  'lexeme',
  'lexeme_form',
  'word_sense',
  'translation',
  'pronunciation',
  'example_sentence',
  'example_link',
  'example_translation',
  'word_relation',
  'grammar_link',
  'media_asset',
  'media_link',
  'dataset_release',
  'id_remap',
];

/// Rows of [release] missing from the union of [packs], and rows of the
/// union not in [release], per table (Requirement 2.3). Both are zero for a
/// lossless split. Rows are compared on every column with SQL `EXCEPT`, so
/// memory stays bounded. At most 9 packs (SQLite's attach limit).
///
/// With [referencedSourceRecordsOnly], `source_record` rows of [release]
/// that no row points at are left out of the comparison. The splitter copies
/// only source records some copied row references, so such rows (see
/// [unreferencedSourceRecords]) are in no pack.
///
/// With [selection] (a Tier_Assignment whose unlisted lexemes are `none`),
/// [release] is first restricted to the selected lexemes and the rows they
/// own, by the splitter's own copy rules (vocabulary-selection
/// Requirement 3.4).
Map<String, ({int missing, int extra})> compareSplit(
    File release, List<File> packs,
    {bool referencedSourceRecordsOnly = false, File? selection}) {
  if (packs.length > 9) {
    throw ArgumentError.value(packs.length, 'packs', 'at most 9');
  }
  String uri(File f) =>
      '${Uri.file(f.absolute.path, windows: Platform.isWindows)}?mode=ro';
  final db = sqlite.sqlite3.open(':memory:', uri: true);
  try {
    db.execute('PRAGMA temp_store = FILE');
    db.execute('ATTACH DATABASE ? AS src', [uri(release)]);
    for (final (i, p) in packs.indexed) {
      db.execute('ATTACH DATABASE ? AS p$i', [uri(p)]);
    }
    bool srcHas(String table) => db.select(
        "SELECT 1 FROM src.sqlite_master WHERE type = 'table' AND name = ?",
        [table]).isNotEmpty;
    if (selection != null) {
      db.execute('CREATE TEMP TABLE lex (id TEXT NOT NULL PRIMARY KEY) '
          'WITHOUT ROWID');
      final ins = db.prepare('INSERT OR IGNORE INTO temp.lex VALUES (?)');
      db.execute('BEGIN');
      for (final line in selection.readAsLinesSync()) {
        final parts = line.trim().split('\t');
        if (parts.length == 2 && parts[1] != _none) ins.execute([parts[0]]);
      }
      db.execute('COMMIT');
      ins.close();
      db.execute('CREATE TEMP TABLE sense (id TEXT NOT NULL PRIMARY KEY) '
          'WITHOUT ROWID');
      db.execute('INSERT INTO temp.sense SELECT stable_id FROM '
          'src.word_sense WHERE lexeme_id IN temp.lex');
      db.execute('CREATE TEMP TABLE form (id TEXT NOT NULL PRIMARY KEY) '
          'WITHOUT ROWID');
      db.execute('INSERT INTO temp.form SELECT stable_id FROM '
          'src.lexeme_form WHERE lexeme_id IN temp.lex');
      final hasLinks = srcHas('example_link');
      // The copy rules, with the pack's tables replaced by these views.
      for (final (table, rule) in _copyRules) {
        if (!srcHas(table)) continue;
        final where = (table == 'example_sentence' && !hasLinks
                ? 's.word_sense_id IN temp.sense OR s.lexeme_id IN temp.lex'
                : rule)
            .replaceAllMapped(RegExp(r'\bp\.(\w+)'), (m) => 'temp.sel_${m[1]}');
        db.execute('CREATE TEMP TABLE sel_$table AS SELECT s.* '
            'FROM src.$table s WHERE $where');
      }
    }
    final out = <String, ({int missing, int extra})>{};
    for (final t in splitTables) {
      if (db.select("SELECT 1 FROM src.sqlite_master WHERE type = 'table' "
              'AND name = ?', [t]).isEmpty) {
        continue;
      }
      final cols = [
        for (final r in db.select('PRAGMA src.table_info($t)'))
          r['name'] as String,
      ].join(', ');
      // A format 4 pack is compared with its attribution texts resolved.
      String packCols(int i) => t == 'source_record' &&
              db.select("SELECT 1 FROM p$i.sqlite_master WHERE type = 'table' "
                  "AND name = 'source_attribution'").isNotEmpty
          ? cols
              .split(', ')
              .map((c) => c == 'attribution_text'
                  ? '${resolvedAttributionSql('s', 'p$i')} AS attribution_text'
                  : 's.$c')
              .join(', ')
          : cols;
      final union = [
        for (var i = 0; i < packs.length; i++)
          'SELECT ${packCols(i)} FROM p$i.$t'
              '${t == 'source_record' ? ' s' : ''}',
      ].join(' UNION ');
      int count(String sql) =>
          db.select('SELECT count(*) FROM ($sql)').first.columnAt(0) as int;
      final where = t == 'source_record' && referencedSourceRecordsOnly
          ? ' WHERE id IN ($_referencedSources)'
          : '';
      final base = selection == null ? 'src.$t' : 'temp.sel_$t';
      out[t] = (
        missing: count(
            'SELECT $cols FROM $base$where EXCEPT SELECT * FROM ($union)'),
        extra: count('SELECT * FROM ($union) EXCEPT SELECT $cols FROM $base'),
      );
    }
    return out;
  } finally {
    db.close();
  }
}

