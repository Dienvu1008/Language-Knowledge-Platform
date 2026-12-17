import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:lexicon_core/lexicon_core.dart';
// ignore: implementation_imports
import 'package:lexicon_data/src/knowledge/knowledge_database.dart'
    show KnowledgeDatabase;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'adapters/cedict_adapter.dart' show unknownPartOfSpeech;
import 'example_linker.dart';
import 'form_linker.dart';
import 'identifiers.dart';
import 'license_gate.dart';
import 'model.dart';
import 'pipeline.dart';
import 'publish.dart';
import 'record_schema.dart';
import 'stages.dart';

/// Progress of a streaming run, reported after every batch.
final class StreamingProgress {
  const StreamingProgress({
    required this.sourceName,
    required this.recordsRead,
    required this.recordsPublished,
    required this.excluded,
  });

  final String sourceName;
  final int recordsRead;
  final int recordsPublished;
  final int excluded;
}

/// Outcome of [StreamingImportPipeline.run].
final class StreamingRunResult {
  const StreamingRunResult({
    required this.published,
    required this.rejections,
    required this.excludedCount,
    required this.validationSample,
    required this.validationReportFile,
    required this.stagesRun,
  });

  final PublishResult published;
  final List<SourceRejection> rejections;

  /// Number of records excluded by Validate or as duplicates.
  final int excludedCount;

  /// The first excluded records (at most [StreamingImportPipeline.sampleSize]).
  final List<ValidationReportEntry> validationSample;

  /// Every exclusion, one JSON object per line.
  final File validationReportFile;
  final List<PipelineStage> stagesRun;
}

/// Runs the same stages as [ImportPipeline] over sources too large to hold in
/// memory. Records are processed in batches that end at a lexeme boundary
/// (adapters emit a lexeme before the records that reference it), written to
/// a staging database, and published in Stable_Identifier order, so the
/// release bytes do not depend on batch size or input order (Requirement 4.9).
final class StreamingImportPipeline {
  StreamingImportPipeline({
    required this.licenseManifest,
    required this.publishConfig,
    this.policy = const EnrichmentPolicy(),
    this.previous,
    this.batchSize = 20000,
    this.sampleSize = 1000,
    this.stagingDirectory,
    this.mergeLexemes = false,
    this.onProgress,
    this.onPublishStep,
  }) : assert(batchSize > 0);

  final SourceLicenseManifest licenseManifest;
  final PublishConfig publishConfig;
  final EnrichmentPolicy policy;
  final PreviousReleaseLookup? previous;
  final int batchSize;
  final int sampleSize;

  /// Directory for the temporary staging database (default: system temp).
  final Directory? stagingDirectory;

  /// Merge lexemes that share language, lemma and part of speech, across
  /// and within sources (see [StreamingPublisher.mergeLexemes]).
  final bool mergeLexemes;
  final void Function(StreamingProgress)? onProgress;

  /// Called after each step of publishing with the step's duration.
  final void Function(String step, Duration elapsed)? onPublishStep;

  Future<StreamingRunResult> run({
    required List<ImportAdapter> adapters,
    required Map<String, SourceConfig> configs,
  }) async {
    final ran = <PipelineStage>[PipelineStage.source];
    final rejections = <SourceRejection>[];
    final accepted = <(ImportAdapter, SourceConfig, SourceLicenseEntry)>[];
    for (final adapter in adapters) {
      final decision = checkLicense(licenseManifest, adapter.sourceName);
      if (!decision.isAccepted) {
        rejections.add(decision.rejection!);
        continue;
      }
      final config = configs[adapter.sourceName];
      if (config == null) {
        rejections.add(SourceRejection(
          sourceName: adapter.sourceName,
          reason: 'No SourceConfig supplied.',
        ));
        continue;
      }
      accepted.add((adapter, config, decision.entry!));
    }
    ran.addAll(const [
      PipelineStage.import,
      PipelineStage.normalize,
      PipelineStage.validate,
      PipelineStage.enrich,
      PipelineStage.qualityReview,
      PipelineStage.publish,
    ]);

    final dir = publishConfig.outputDirectory..createSync(recursive: true);
    final reportFile =
        File('${dir.path}${Platform.pathSeparator}validation_report.jsonl');
    final report = reportFile.openWrite();
    final sample = <ValidationReportEntry>[];
    var excluded = 0;
    void exclude(ValidationReportEntry e) {
      excluded++;
      if (sample.length < sampleSize) sample.add(e);
      report.writeln(jsonEncode({
        'recordId': e.recordId,
        'violatedConstraint': e.violatedConstraint
      }));
    }

    final publisher = StreamingPublisher(publishConfig,
        stagingDirectory: stagingDirectory,
        mergeLexemes: mergeLexemes,
        onStep: onPublishStep);
    await publisher.open();
    final state = ValidationState();
    final enrich = enrichStage(policy: policy, previous: previous);

    try {
      for (var rank = 0; rank < accepted.length; rank++) {
        final (adapter, config, license) = accepted[rank];
        var batch = <PipelineRecord>[];
        var read = 0;
        Future<void> flush() async {
          if (batch.isEmpty) return;
          final context = StageContext();
          var records = normalizeStage(batch, context);
          records = validateBatch(records, context, state);
          records = await enrich(records, context);
          context.validationReport.forEach(exclude);
          publisher.add(records, sourceRank: rank);
          batch = <PipelineRecord>[];
          onProgress?.call(StreamingProgress(
            sourceName: adapter.sourceName,
            recordsRead: read,
            recordsPublished: publisher.recordCount,
            excluded: excluded,
          ));
        }

        await for (final raw in adapter.read(config)) {
          // Batches end before a record that others reference, so every
          // reference points into this batch or an earlier one.
          if (batch.length >= batchSize &&
              (raw.entityType == EntityTypes.lexeme ||
                  raw.entityType == EntityTypes.corpusSentence)) {
            await flush();
          }
          read++;
          batch.add(attachProvenance(
            raw: raw,
            sourceName: adapter.sourceName,
            config: config,
            license: license,
          ));
        }
        await flush();
      }
      final published = await publisher.finish(onDuplicate: exclude);
      return StreamingRunResult(
        published: published,
        rejections: List.unmodifiable(rejections),
        excludedCount: excluded,
        validationSample: List.unmodifiable(sample),
        validationReportFile: reportFile,
        stagesRun: List.unmodifiable(ran),
      );
    } finally {
      await report.close();
      publisher.discardStaging();
    }
  }
}

String _str(PipelineRecord r, String f) => r.fields[f]! as String;
String? _optStr(PipelineRecord r, String f) => r.fields[f] as String?;
int _secs(DateTime t) => t.toUtc().millisecondsSinceEpoch ~/ 1000;
String _safe(String version) =>
    version.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

String _canon(String raw) => switch (LanguageCode.parse(raw)) {
      Success(:final value) => value.tag,
      Failure() => raw,
    };

/// Publish stage for [StreamingImportPipeline]. [add] appends batches to a
/// staging database without indexes; [finish] sorts them into the release in
/// Stable_Identifier order and writes the manifest, `id_remap.json` and
/// `release_history.sqlite`.
///
/// The staging tables have no indexes, so SQLite builds the release with its
/// external sorter (sequential reads and writes) instead of following an
/// index through the staging file. Duplicate Stable_Identifiers are resolved
/// while sorting: the first occurrence is kept and the others are reported.
final class StreamingPublisher {
  StreamingPublisher(this.config,
      {Directory? stagingDirectory, this.mergeLexemes = false, this.onStep})
      : stagingDirectory = stagingDirectory ?? Directory.systemTemp;

  final PublishConfig config;

  /// Called after each publish step with its duration (build diagnostics).
  final void Function(String step, Duration elapsed)? onStep;

  /// Most corpus sentences linked to one lexeme per source (PM-1).
  int get sentenceCap => config.sentenceCap;

  /// When true, lexemes with the same language, lemma and part of speech
  /// become one lexeme with the Stable_Identifier [mergedLexemeId], whatever
  /// source or etymology they came from. Its senses keep their own
  /// identifiers and provenance and are renumbered: earlier sources first
  /// (source order of the run), then each source's own order. Duplicate
  /// pronunciations (same IPA and region) and duplicate lexeme-level
  /// translations (same target language and text) are kept once. The merged
  /// lexeme row takes the source record of its first contributor.
  final bool mergeLexemes;

  /// Where the staging database lives. Defaults to the system temp
  /// directory; put it on a fast local disk for large sources.
  final Directory stagingDirectory;

  /// Distinguishes this publisher's temporary files from those of other
  /// publishers in the same process (e.g. concurrent test suites). Only temp
  /// file names use it; the release bytes do not.
  final String _token =
      '${pid}_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1 << 30)}';

  File? _staging;
  sqlite.Database? _db;
  final Map<String, sqlite.PreparedStatement> _stmts = {};
  final Set<String> _languages = <String>{};
  int _records = 0;

  /// Records appended so far (duplicates are only removed by [finish]).
  int get recordCount => _records;

  File _file(String name) =>
      File('${config.outputDirectory.path}${Platform.pathSeparator}$name');

  static const _copyOrder = {
    'source_record': 'id',
    'lexeme': 'stable_id',
    'lexeme_form': 'stable_id',
    'word_sense': 'stable_id',
    'translation': 'stable_id',
    'pronunciation': 'stable_id',
    'example_sentence': 'stable_id',
    'word_relation': 'stable_id',
  };

  static const _countTables = {
    EntityTypes.lexeme: 'lexeme',
    EntityTypes.wordSense: 'word_sense',
    EntityTypes.translation: 'translation',
    EntityTypes.pronunciation: 'pronunciation',
    EntityTypes.exampleSentence: 'example_sentence',
    EntityTypes.wordRelation: 'word_relation',
  };

  Future<void> open() async {
    config.outputDirectory.createSync(recursive: true);
    stagingDirectory.createSync(recursive: true);
    final staging = _staging = File('${stagingDirectory.path}'
        '${Platform.pathSeparator}lkp_staging_${_safe(config.version)}_$_token.sqlite');
    if (staging.existsSync()) staging.deleteSync();
    // The release schema gives the column lists; the staging copies are
    // created from it without constraints or indexes.
    await createReleaseSchema(staging);
    final db = _db = sqlite.sqlite3.open(staging.path);
    db.execute('PRAGMA foreign_keys = OFF');
    db.execute('PRAGMA journal_mode = OFF');
    db.execute('PRAGMA synchronous = OFF');
    for (final table in _copyOrder.keys) {
      db.execute('CREATE TABLE s_$table AS SELECT * FROM $table WHERE 0');
    }
    db.execute('CREATE TABLE s_meta (stable_id TEXT, entity_type TEXT, '
        'source_key TEXT, fingerprint TEXT, update_history TEXT)');
    db.execute(
        'CREATE TABLE s_lexmap (old_id TEXT, new_id TEXT, rank INTEGER)');
    db.execute('CREATE TABLE s_corpus (stable_id TEXT, corpus_order INTEGER)');
    db.execute('CREATE TABLE s_example_translation (example_id TEXT, '
        'translation_example_id TEXT)');
    // Vocabulary selection: forms, form-of links and lexeme metadata, keyed
    // by the lexeme's own id and mapped to the merged id in _copyRecords.
    db.execute('CREATE TABLE s_form_src (lexeme_id TEXT, form_text TEXT, '
        'kind TEXT)');
    db.execute('CREATE TABLE s_form_of (lexeme_id TEXT, target_lemma TEXT, '
        'kind TEXT)');
    db.execute('CREATE TABLE s_lexeme_meta (lexeme_id TEXT, form_of_only '
        'INTEGER, proper_noun INTEGER, tags TEXT)');
    // Commons recordings per lexeme (pm-2-audio D4).
    db.execute('CREATE TABLE s_lexeme_audio (lexeme_id TEXT, file TEXT, '
        'region TEXT, rank INTEGER, source_rank INTEGER)');
    // Chinese lexemes and whether their source gave pinyin (D2).
    db.execute('CREATE TABLE s_zh (old_id TEXT, lemma TEXT, has_pinyin '
        'INTEGER)');
    _stmts
      ..['zh'] = db.prepare('INSERT INTO s_zh VALUES (?,?,?)')
      ..['lexmap'] = db
          .prepare('INSERT INTO s_lexmap (old_id, new_id, rank) VALUES (?,?,?)')
      ..['meta'] = db.prepare('INSERT INTO s_meta (stable_id, entity_type, '
          'source_key, fingerprint, update_history) VALUES (?,?,?,?,?)')
      ..['source'] = db.prepare(
          'INSERT INTO s_source_record (id, source_name, license_id, '
          'attribution_text, language_code, import_timestamp, dataset_version, '
          'verification_status, content_origin, update_history) '
          'VALUES (?,?,?,?,?,?,?,?,?,?)')
      ..[EntityTypes.lexeme] = db.prepare(
          'INSERT INTO s_lexeme (stable_id, lemma, folded_lemma, language_code, '
          'part_of_speech, source_record_id) VALUES (?,?,?,?,?,?)')
      ..[EntityTypes.wordSense] = db.prepare(
          'INSERT INTO s_word_sense (stable_id, lexeme_id, definition_text, '
          'definition_language_code, sense_order, source_record_id) '
          'VALUES (?,?,?,?,?,?)')
      ..[EntityTypes.translation] = db.prepare(
          'INSERT INTO s_translation (stable_id, word_sense_id, lexeme_id, '
          'sense_unknown, target_text, folded_target_text, '
          'target_language_code, source_record_id) VALUES (?,?,?,?,?,?,?,?)')
      ..[EntityTypes.pronunciation] = db.prepare(
          'INSERT INTO s_pronunciation (stable_id, lexeme_id, ipa, region, '
          'audio_asset_ref, source_record_id) VALUES (?,?,?,?,?,?)')
      ..[EntityTypes.exampleSentence] = db.prepare(
          'INSERT INTO s_example_sentence (stable_id, word_sense_id, lexeme_id, '
          'sentence_text, language_code, source_record_id) '
          'VALUES (?,?,?,?,?,?)')
      ..[EntityTypes.wordRelation] = db.prepare(
          'INSERT INTO s_word_relation (stable_id, from_lexeme_id, to_lexeme_id, '
          'relation_type, source_record_id) VALUES (?,?,?,?,?)')
      ..[EntityTypes.corpusSentence] = db.prepare(
          'INSERT INTO s_example_sentence (stable_id, word_sense_id, lexeme_id, '
          'sentence_text, language_code, source_record_id) '
          'VALUES (?,NULL,NULL,?,?,?)')
      ..['corpus'] = db.prepare(
          'INSERT INTO s_corpus (stable_id, corpus_order) VALUES (?,?)')
      ..['formSrc'] = db.prepare('INSERT INTO s_form_src VALUES (?,?,?)')
      ..['formOf'] = db.prepare('INSERT INTO s_form_of VALUES (?,?,?)')
      ..['lexemeMeta'] =
          db.prepare('INSERT INTO s_lexeme_meta VALUES (?,?,?,?)')
      ..['lexemeAudio'] =
          db.prepare('INSERT INTO s_lexeme_audio VALUES (?,?,?,?,?)')
      ..[EntityTypes.sentenceTranslation] = db.prepare(
          'INSERT INTO s_example_translation (example_id, '
          'translation_example_id) VALUES (?,?)');
  }

  /// Appends one enriched batch. [sourceRank] is the position of the
  /// records' source in the run; it orders merged senses.
  void add(List<PipelineRecord> records, {int sourceRank = 0}) {
    final db = _db!;
    db.execute('BEGIN');
    try {
      for (final r in records) {
        final id = _str(r, 'stableId');
        final p = r.provenance;
        final history = jsonEncode(updateHistoryToJson(p.updateHistory));
        _stmts['meta']!.execute([
          id,
          r.entityType,
          r.sourceRecordKey,
          contentFingerprint(r),
          history,
        ]);
        _records++;
        final pl = p.languageCode.tag;
        _languages.add(pl);
        if (r.entityType == EntityTypes.sentenceTranslation) {
          // A pair has no row of its own and no source record: each
          // sentence keeps its own attribution.
          _stmts[r.entityType]!
              .execute([_str(r, 'fromSentenceId'), _str(r, 'toSentenceId')]);
          continue;
        }
        final src = _str(r, 'sourceRecordId');
        _stmts['source']!.execute([
          src,
          p.sourceName,
          p.licenseId,
          p.attributionText,
          pl,
          _secs(p.importTimestamp),
          p.datasetVersion,
          p.verificationStatus.name,
          p.contentOrigin.name,
          history,
        ]);
        String lc(String? raw) {
          final c = _canon(raw ?? pl);
          _languages.add(c);
          return c;
        }

        final stmt = _stmts[r.entityType]!;
        switch (r.entityType) {
          case EntityTypes.lexeme:
            final lemma = _str(r, 'lemma');
            final lang = lc(null);
            final pos = _optStr(r, 'partOfSpeech');
            stmt.execute([id, lemma, _str(r, 'foldedLemma'), lang, pos, src]);
            final pinyin = _optStr(r, 'pinyin');
            _stmts['lexmap']!.execute([
              id,
              !mergeLexemes
                  ? id
                  : lang == 'zh'
                      ? mergedChineseLexemeId(lemma, pinyin).value
                      : mergedLexemeId(lang, pos ?? '', lemma).value,
              sourceRank,
            ]);
            if (mergeLexemes && lang == 'zh') {
              _stmts['zh']!.execute([id, lemma, pinyin == null ? 0 : 1]);
            }
            addLexemeExtras(r.fields, id,
                form: _stmts['formSrc']!.execute,
                formOf: _stmts['formOf']!.execute,
                meta: _stmts['lexemeMeta']!.execute,
                audio: (row) =>
                    _stmts['lexemeAudio']!.execute([...row, sourceRank]));
          case EntityTypes.wordSense:
            stmt.execute([
              id,
              _str(r, 'lexemeId'),
              _str(r, 'definitionText'),
              lc(_optStr(r, 'definitionLanguageCode')),
              r.fields['senseOrder'],
              src,
            ]);
          case EntityTypes.translation:
            final senseId = _optStr(r, 'wordSenseId');
            stmt.execute([
              id,
              senseId,
              _optStr(r, 'lexemeId'),
              senseId == null ? 1 : 0,
              _str(r, 'targetText'),
              _str(r, 'foldedTargetText'),
              lc(_str(r, 'targetLanguageCode')),
              src,
            ]);
          case EntityTypes.pronunciation:
            stmt.execute([
              id,
              _str(r, 'lexemeId'),
              _optStr(r, 'ipa'),
              _optStr(r, 'region'),
              _optStr(r, 'audioAssetReference'),
              src,
            ]);
          case EntityTypes.exampleSentence:
            stmt.execute([
              id,
              _optStr(r, 'wordSenseId'),
              _optStr(r, 'lexemeId'),
              _str(r, 'text'),
              lc(_optStr(r, 'languageCode')),
              src,
            ]);
          case EntityTypes.wordRelation:
            stmt.execute([
              id,
              _str(r, 'fromLexemeId'),
              _str(r, 'toLexemeId'),
              _str(r, 'relationType'),
              src,
            ]);
          case EntityTypes.corpusSentence:
            stmt.execute(
                [id, _str(r, 'text'), lc(_optStr(r, 'languageCode')), src]);
            _stmts['corpus']!.execute([id, r.fields['corpusOrder']]);
        }
      }
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  /// Builds the release from the staging database. Every record whose
  /// Stable_Identifier already occurred is passed to [onDuplicate].
  Future<PublishResult> finish(
      {void Function(ValidationReportEntry)? onDuplicate}) async {
    final staging = _db!;
    for (final s in _stmts.values) {
      s.dispose();
    }
    _stmts.clear();

    // Duplicates: every occurrence after the first, in input order.
    final dupStmt = staging.prepare(
        'SELECT stable_id, entity_type, source_key FROM (SELECT stable_id, '
        'entity_type, source_key, row_number() OVER (PARTITION BY stable_id '
        'ORDER BY rowid) AS n FROM s_meta) WHERE n > 1');
    try {
      final dups = dupStmt.selectCursor();
      while (dups.moveNext()) {
        final row = dups.current;
        onDuplicate?.call(ValidationReportEntry(
            recordId: row.columnAt(0) as String,
            violatedConstraint: 'duplicate sourceRecordKey '
                '"${row.columnAt(2)}" for ${row.columnAt(1)}'));
      }
    } finally {
      dupStmt.dispose();
    }

    // idRemap checks (Requirement 3.10), in one scan.
    if (config.idRemap.isNotEmpty) {
      final wanted = {...config.idRemap.keys, ...config.idRemap.values};
      final present = {
        for (final row in staging.select(
            'SELECT stable_id FROM s_meta WHERE entity_type <> ? AND '
            'stable_id IN (${List.filled(wanted.length, '?').join(',')}) '
            'UNION SELECT new_id FROM s_lexmap WHERE new_id IN '
            '(${List.filled(wanted.length, '?').join(',')})',
            [EntityTypes.lexeme, ...wanted, ...wanted]))
          row.columnAt(0) as String,
      };
      for (final e in config.idRemap.entries) {
        if (present.contains(e.key)) {
          throw ArgumentError.value(
              e.key, 'idRemap', 'old identifier still exists in the release');
        }
        if (!present.contains(e.value)) {
          throw ArgumentError.value(
              e.value, 'idRemap', 'new identifier is not in the release');
        }
      }
    }

    // Digest of the sorted record fingerprints, as in publishRelease.
    final digestOut = _DigestSink();
    final digestIn = sha256.startChunkedConversion(digestOut);
    final digestStmt = staging.prepare('SELECT stable_id, fingerprint '
        'FROM s_meta ORDER BY stable_id, rowid');
    try {
      final cursor = digestStmt.selectCursor();
      String? previousId;
      while (cursor.moveNext()) {
        final row = cursor.current;
        final id = row.columnAt(0) as String;
        if (id == previousId) continue;
        digestIn.add(utf8
            .encode('${previousId == null ? '' : '\n'}$id:${row.columnAt(1)}'));
        previousId = id;
      }
    } finally {
      digestStmt.dispose();
    }
    digestIn.close();
    staging.dispose();
    _db = null;
    final stagingPath = _staging!.path;

    // The release and history files are built next to the staging database
    // (a fast local disk) and copied to the output directory when complete:
    // building FTS indexes reads back their own segments, which is slow on a
    // spinning disk.
    File work(String name) => File('${stagingDirectory.path}'
        '${Platform.pathSeparator}lkp_build_${_token}_$name');
    final base = 'knowledge_${_safe(config.version)}';
    final dbFile = _file('$base.sqlite');
    final buildFile = work('$base.sqlite');
    for (final f in [dbFile, buildFile]) {
      for (final suffix in ['', '-journal', '-wal', '-shm']) {
        final g = File('${f.path}$suffix');
        if (g.existsSync()) g.deleteSync();
      }
    }
    await createReleaseSchema(buildFile);
    final metadataFile = _file(releaseMetadataFileName);
    final metadataBuild = work(releaseMetadataFileName);
    for (final f in [metadataFile, metadataBuild]) {
      if (f.existsSync()) f.deleteSync();
    }

    final counts = <String, int>{
      for (final t in EntityTypes.all.toList()..sort()) t: 0,
    };
    final langCodes = {for (final l in _languages) _canon(l)}.toList()..sort();
    final db = sqlite.sqlite3.open(buildFile.path);
    try {
      db.execute('PRAGMA foreign_keys = OFF');
      db.execute('PRAGMA journal_mode = OFF');
      db.execute('PRAGMA synchronous = OFF');
      db.execute('PRAGMA cache_size = -262144');
      db.execute('ATTACH DATABASE ? AS staging', [stagingPath]);
      db.execute('BEGIN');
      final insLang =
          db.prepare('INSERT INTO language (code, name) VALUES (?, ?)');
      for (final c in langCodes) {
        insLang.execute([c, c]);
      }
      insLang.dispose();
      final watch = Stopwatch()..start();
      void step(String name) {
        onStep?.call(name, watch.elapsed);
        watch.reset();
      }

      _copyRecords(db, step);
      // Vocabulary selection: forms of the final lexemes, before linking so
      // that corpus sentences can link through forms.
      final formStats = const FormLinker().run(db);
      step('form links');
      // PM-1: link corpus sentences to the final (merged) lexemes, drop the
      // unlinked ones, then check the new tables' integrity.
      ExampleLinker.createCorpusTable(db);
      db.execute('INSERT OR IGNORE INTO temp.corpus (example_id, corpus_order) '
          'SELECT stable_id, corpus_order FROM staging.s_corpus '
          'ORDER BY stable_id, rowid');
      db.execute('INSERT OR IGNORE INTO main.example_translation (example_id, '
          'translation_example_id) SELECT example_id, translation_example_id '
          'FROM staging.s_example_translation '
          'ORDER BY example_id, translation_example_id');
      step('corpus tables');
      final link =
          ExampleLinker(
                  sentenceCap: sentenceCap,
                  onStep: step,
                  segmentation: config.segmentation)
              .run(db);
      checkReleaseIntegrity(db);
      step('integrity check');
      final droppedSources = deleteUnreferencedSourceRecords(db);
      step('unreferenced source records');
      writeReleaseMetadata(db, metadataBuild.path);
      step('release metadata');
      // Rows were inserted in Stable_Identifier order, so rowid order is
      // Stable_Identifier order.
      db.execute('INSERT INTO lexeme_fts (stable_id, lemma, folded_lemma) '
          'SELECT stable_id, lemma, folded_lemma FROM main.lexeme '
          'ORDER BY rowid');
      db.execute('INSERT INTO lemma_trigram (stable_id, lemma) '
          'SELECT stable_id, lemma FROM main.lexeme ORDER BY rowid');
      db.execute(
          'INSERT INTO translation_fts (stable_id, target_text, folded_text) '
          'SELECT stable_id, target_text, folded_target_text '
          'FROM main.translation ORDER BY rowid');
      db.execute('INSERT INTO definition_fts (stable_id, definition_text) '
          'SELECT stable_id, definition_text FROM main.word_sense '
          'ORDER BY rowid');
      step('FTS tables');
      db.execute(
          'INSERT INTO dataset_release (version, checksum, published_at) '
          'VALUES (?,?,?)',
          [
            config.version,
            digestOut.value.toString(),
            _secs(config.publishedAt)
          ]);
      final remap = config.idRemap.keys.toList()..sort();
      for (final k in remap) {
        db.execute(
            'INSERT INTO id_remap (old_stable_id, new_stable_id, '
            'dataset_release_version) VALUES (?,?,?)',
            [k, config.idRemap[k], config.version]);
      }
      int count(String table) =>
          db.select('SELECT count(*) FROM main.$table').first.columnAt(0)
              as int;
      for (final e in _countTables.entries) {
        counts[e.key] = count(e.value);
      }
      counts['sourceRecord'] = count('source_record');
      counts['language'] = langCodes.length;
      counts['idRemap'] = config.idRemap.length;
      counts['exampleLink'] = link.links;
      counts['exampleTranslation'] = link.translations;
      counts['corpusSentencesDropped'] = link.droppedSentences;
      counts['lexemeForm'] = formStats.forms;
      counts['formOfUnresolved'] = formStats.formOfUnresolved;
      counts['sourceRecordsUnreferencedDropped'] = droppedSources;
      db.execute('COMMIT');
      step('counts and commit');
      db.execute('DETACH DATABASE staging');
      for (final fts in [
        'lexeme_fts',
        'translation_fts',
        'definition_fts',
        'lemma_trigram',
      ]) {
        db.execute("INSERT INTO $fts($fts) VALUES ('optimize')");
      }
      step('FTS optimize');
      db.execute('PRAGMA journal_mode = DELETE');
      db.execute('VACUUM');
      step('VACUUM');
    } finally {
      db.dispose();
    }

    final historyFile = _file('release_history.sqlite');
    final historyBuild = work('release_history.sqlite');
    for (final f in [historyFile, historyBuild]) {
      if (f.existsSync()) f.deleteSync();
    }
    final hist = sqlite.sqlite3.open(historyBuild.path);
    try {
      hist.execute('PRAGMA journal_mode = OFF');
      hist.execute('PRAGMA synchronous = OFF');
      hist.execute('CREATE TABLE history (stable_id TEXT NOT NULL PRIMARY KEY, '
          'fingerprint TEXT NOT NULL, update_history TEXT NOT NULL)');
      hist.execute('ATTACH DATABASE ? AS staging', [stagingPath]);
      hist.execute('INSERT OR IGNORE INTO main.history SELECT stable_id, '
          'fingerprint, update_history FROM staging.s_meta '
          'ORDER BY stable_id, rowid');
      hist.execute('DETACH DATABASE staging');
      hist.execute('PRAGMA journal_mode = DELETE');
      hist.execute('VACUUM');
    } finally {
      hist.dispose();
    }

    await _moveInto(buildFile, dbFile);
    await _moveInto(historyBuild, historyFile);
    await _moveInto(metadataBuild, metadataFile);
    final checksum = (await sha256.bind(dbFile.openRead()).first).toString();
    final sortedRemap = {
      for (final k in (config.idRemap.keys.toList()..sort()))
        k: config.idRemap[k]!,
    };
    final manifest = <String, Object?>{
      'version': config.version,
      'schemaVersion': KnowledgeDatabase.knowledgeSchemaVersion,
      'formatVersion': KnowledgeDatabase.formatVersion,
      'databaseFile': dbFile.uri.pathSegments.last,
      'checksum': checksum,
      'checksumAlgorithm': 'sha256',
      'publishedAt': _secs(config.publishedAt),
      'counts': {for (final k in counts.keys.toList()..sort()) k: counts[k]!},
      'idRemap': sortedRemap,
    };
    const json = JsonEncoder.withIndent('  ');
    final manifestFile = _file('release_manifest.json')
      ..writeAsStringSync('${json.convert(manifest)}\n');
    final remapFile = _file('id_remap.json')
      ..writeAsStringSync('${json.convert(sortedRemap)}\n');
    return PublishResult(
      databaseFile: dbFile,
      manifestFile: manifestFile,
      idRemapFile: remapFile,
      historyFile: historyFile,
      manifest: manifest,
    );
  }

  /// Copies the staging tables into the attached release in
  /// Stable_Identifier order, applying the lexeme map (identity unless
  /// [mergeLexemes]). `INSERT OR IGNORE` keeps the first occurrence of a
  /// duplicate identifier.
  void _copyRecords(sqlite.Database db, void Function(String) step) {
    db.execute('CREATE TEMP TABLE lexmap (old_id TEXT NOT NULL PRIMARY KEY, '
        'new_id TEXT NOT NULL, rank INTEGER NOT NULL) WITHOUT ROWID');
    db.execute('INSERT OR IGNORE INTO temp.lexmap '
        'SELECT old_id, new_id, rank FROM staging.s_lexmap ORDER BY rowid');
    // Chinese D2: an entry without pinyin joins the only Word with its
    // lemma; with none or several it stays a Word of its own.
    db.execute('CREATE TEMP TABLE zh_src (old_id TEXT NOT NULL PRIMARY KEY, '
        'lemma TEXT NOT NULL, has_pinyin INTEGER NOT NULL, senses INTEGER '
        'NOT NULL DEFAULT 0) WITHOUT ROWID');
    db.execute('INSERT OR IGNORE INTO temp.zh_src (old_id, lemma, has_pinyin) '
        'SELECT old_id, lemma, has_pinyin FROM staging.s_zh ORDER BY rowid');
    // Keyed, so the UPDATE below looks each lexeme up instead of scanning
    // (without the key it took 8.6 h in the 2026.12.16 build).
    db.execute('CREATE TEMP TABLE zh_senses (id TEXT NOT NULL PRIMARY KEY, '
        'n INTEGER NOT NULL) WITHOUT ROWID');
    db.execute('INSERT INTO temp.zh_senses SELECT w.lexeme_id, count(*) '
        'FROM staging.s_word_sense w WHERE w.lexeme_id IN '
        '(SELECT old_id FROM temp.zh_src) GROUP BY w.lexeme_id');
    db.execute('UPDATE temp.zh_src SET senses = coalesce((SELECT s.n FROM '
        'temp.zh_senses s WHERE s.id = zh_src.old_id), 0)');
    db.execute('DROP TABLE temp.zh_senses');
    db.execute('CREATE TEMP TABLE zh_words AS SELECT z.lemma AS lemma, '
        'm.new_id AS new_id FROM temp.zh_src z JOIN temp.lexmap m '
        'ON m.old_id = z.old_id WHERE z.has_pinyin = 1 '
        'GROUP BY z.lemma, m.new_id');
    db.execute('CREATE INDEX temp.idx_zh_words ON zh_words (lemma, new_id)');
    db.execute('UPDATE temp.lexmap SET new_id = (SELECT w.new_id FROM '
        'temp.zh_words w WHERE w.lemma = (SELECT z.lemma FROM temp.zh_src z '
        'WHERE z.old_id = lexmap.old_id)) WHERE old_id IN (SELECT z.old_id '
        'FROM temp.zh_src z WHERE z.has_pinyin = 0 AND (SELECT count(*) FROM '
        'temp.zh_words w WHERE w.lemma = z.lemma) = 1)');
    db.execute('DROP TABLE temp.zh_words');
    String mapped(String column) => 'coalesce((SELECT m.new_id FROM '
        'temp.lexmap m WHERE m.old_id = $column), $column)';

    db.execute('INSERT OR IGNORE INTO main.source_record '
        'SELECT * FROM staging.s_source_record ORDER BY id, rowid');
    step('copy source_record');
    db.execute('INSERT OR IGNORE INTO main.lexeme (stable_id, lemma, '
        'folded_lemma, language_code, part_of_speech, source_record_id) '
        'SELECT m.new_id, l.lemma, l.folded_lemma, l.language_code, '
        'l.part_of_speech, l.source_record_id FROM staging.s_lexeme l '
        'JOIN temp.lexmap m ON m.old_id = l.stable_id '
        'LEFT JOIN temp.zh_src z ON z.old_id = l.stable_id '
        // Chinese (D2): the row comes from a contributor with a part of
        // speech (CC-CEDICT has none), with pinyin, with the most senses
        // (学习 "to study" before its rare noun sense). Other languages have
        // no zh_src row and keep their order.
        "ORDER BY m.new_id, l.part_of_speech = '$unknownPartOfSpeech', "
        'coalesce(z.has_pinyin, 1) DESC, coalesce(z.senses, 0) DESC, '
        'm.rank, l.stable_id, l.rowid');
    step('copy lexeme');
    db.execute('INSERT OR IGNORE INTO main.lexeme_form '
        'SELECT f.stable_id, ${mapped('f.lexeme_id')}, f.form_text, f.kind '
        'FROM staging.s_lexeme_form f ORDER BY f.stable_id, f.rowid');
    step('copy lexeme_form');
    if (mergeLexemes) {
      db.execute('INSERT OR IGNORE INTO main.word_sense '
          'SELECT stable_id, lexeme_id, definition_text, '
          'definition_language_code, sense_order, source_record_id FROM ('
          'SELECT w.stable_id, coalesce(m.new_id, w.lexeme_id) AS lexeme_id, '
          'w.definition_text, w.definition_language_code, '
          // Chinese: entries of one source in dump order (the page's
          // order), not by staging id, so 中国 "China" is not preceded by
          // the Chūgoku region of a later entry. Other languages unchanged.
          'row_number() OVER (PARTITION BY coalesce(m.new_id, w.lexeme_id) '
          'ORDER BY coalesce(m.rank, 0), '
          'CASE WHEN z.old_id IS NULL THEN 0 ELSE w.rowid END, '
          'w.lexeme_id, w.sense_order, '
          'w.stable_id) - 1 AS sense_order, w.source_record_id '
          'FROM staging.s_word_sense w '
          'LEFT JOIN temp.lexmap m ON m.old_id = w.lexeme_id '
          'LEFT JOIN temp.zh_src z ON z.old_id = w.lexeme_id '
          'WHERE w.rowid IN (SELECT min(rowid) FROM staging.s_word_sense '
          'GROUP BY stable_id)) ORDER BY stable_id');
      db.execute('INSERT OR IGNORE INTO main.translation '
          'SELECT stable_id, word_sense_id, lexeme_id, sense_unknown, '
          'target_text, folded_target_text, target_language_code, '
          'source_record_id FROM (SELECT t.*, row_number() OVER ('
          'PARTITION BY CASE WHEN t.sense_unknown = 1 THEN t.lexeme_id '
          'ELSE t.stable_id END, t.target_language_code, t.target_text '
          'ORDER BY t.rank, t.stable_id) AS n FROM (SELECT x.stable_id, '
          'x.word_sense_id, coalesce(m.new_id, x.lexeme_id) AS lexeme_id, '
          'x.sense_unknown, x.target_text, x.folded_target_text, '
          'x.target_language_code, x.source_record_id, '
          'coalesce(m.rank, 0) AS rank FROM staging.s_translation x '
          'LEFT JOIN temp.lexmap m ON m.old_id = x.lexeme_id) t) '
          'WHERE n = 1 ORDER BY stable_id');
      db.execute('INSERT OR IGNORE INTO main.pronunciation '
          'SELECT stable_id, lexeme_id, lexeme_form_id, ipa, region, '
          'audio_asset_ref, source_record_id FROM (SELECT p.stable_id, '
          'coalesce(m.new_id, p.lexeme_id) AS lexeme_id, p.lexeme_form_id, '
          'p.ipa, p.region, '
          'p.audio_asset_ref, p.source_record_id, row_number() OVER ('
          'PARTITION BY coalesce(m.new_id, p.lexeme_id), p.ipa, '
          "coalesce(p.region, '') ORDER BY coalesce(m.rank, 0), "
          'p.stable_id) AS n FROM staging.s_pronunciation p '
          'LEFT JOIN temp.lexmap m ON m.old_id = p.lexeme_id) '
          'WHERE n = 1 ORDER BY stable_id');
    } else {
      db.execute('INSERT OR IGNORE INTO main.word_sense '
          'SELECT * FROM staging.s_word_sense ORDER BY stable_id, rowid');
      db.execute('INSERT OR IGNORE INTO main.translation '
          'SELECT * FROM staging.s_translation ORDER BY stable_id, rowid');
      db.execute('INSERT OR IGNORE INTO main.pronunciation '
          'SELECT * FROM staging.s_pronunciation ORDER BY stable_id, rowid');
    }
    db.execute('DROP TABLE temp.zh_src');
    step('copy word_sense, translation, pronunciation');
    db.execute('INSERT OR IGNORE INTO main.example_sentence '
        'SELECT e.stable_id, e.word_sense_id, ${mapped('e.lexeme_id')}, '
        'e.sentence_text, e.language_code, e.source_record_id '
        'FROM staging.s_example_sentence e ORDER BY e.stable_id, e.rowid');
    step('copy example_sentence');
    db.execute('INSERT OR IGNORE INTO main.word_relation '
        'SELECT r.stable_id, ${mapped('r.from_lexeme_id')}, '
        '${mapped('r.to_lexeme_id')}, r.relation_type, r.source_record_id '
        'FROM staging.s_word_relation r ORDER BY r.stable_id, r.rowid');
    FormLinker.createTables(db);
    createMetadataTable(db);
    db.execute('INSERT INTO temp.form_src SELECT ${mapped('lexeme_id')}, '
        'form_text, kind FROM staging.s_form_src ORDER BY rowid');
    db.execute('INSERT INTO temp.form_of SELECT ${mapped('lexeme_id')}, '
        'target_lemma, kind FROM staging.s_form_of ORDER BY rowid');
    db.execute('INSERT INTO temp.lexeme_meta_src SELECT '
        '${mapped('lexeme_id')}, form_of_only, proper_noun, tags '
        'FROM staging.s_lexeme_meta ORDER BY rowid');
    db.execute('INSERT INTO temp.lexeme_audio_src SELECT '
        '${mapped('lexeme_id')}, file, region, rank, source_rank '
        'FROM staging.s_lexeme_audio ORDER BY rowid');
    db.execute('DROP TABLE temp.lexmap');
    step('copy relations, forms and metadata');
  }

  /// Closes and deletes the staging database. Safe to call more than once.
  void discardStaging() {
    for (final s in _stmts.values) {
      s.dispose();
    }
    _stmts.clear();
    _db?.dispose();
    _db = null;
    final staging = _staging;
    if (staging != null && staging.existsSync()) staging.deleteSync();
    if (stagingDirectory.existsSync()) {
      for (final e in stagingDirectory.listSync()) {
        if (e is File &&
            e.uri.pathSegments.last.startsWith('lkp_build_${_token}_')) {
          e.deleteSync();
        }
      }
    }
  }
}

/// Stable_Identifier of a merged lexeme (see [StreamingPublisher.mergeLexemes]).
/// Derived from content only, so it does not change when a source is added
/// or removed.
StableId mergedChineseLexemeId(String lemma, String? pinyin) => stableIdFor(
    'merged', EntityTypes.lexeme, 'zh/pinyin:${pinyinKey(pinyin ?? '')}/$lemma');

/// Stable_Identifier of a merged lexeme (see [StreamingPublisher.mergeLexemes]).
/// Chinese uses [mergedChineseLexemeId] instead: the same Simplified lemma
/// and pinyin (without tones) are one Word, whatever the part of speech
/// (chinese-language D2).
StableId mergedLexemeId(
        String languageCode, String partOfSpeech, String lemma) =>
    stableIdFor(
        'merged', EntityTypes.lexeme, '$languageCode/$partOfSpeech/$lemma');

/// Moves [from] to [to]: a rename on the same volume, otherwise a sequential
/// copy followed by deleting [from].
Future<void> _moveInto(File from, File to) async {
  try {
    from.renameSync(to.path);
  } on FileSystemException {
    await from.copy(to.path);
    from.deleteSync();
  }
}

final class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

/// [PreviousReleaseLookup] over a `release_history.sqlite` file written by
/// [StreamingPublisher]. Lookups are indexed, so the history is never loaded
/// into memory as a whole.
final class SqlitePreviousRelease implements PreviousReleaseLookup {
  SqlitePreviousRelease(File file)
      : _db = sqlite.sqlite3.open(file.path, mode: sqlite.OpenMode.readOnly) {
    _stmt = _db.prepare(
        'SELECT fingerprint, update_history FROM history WHERE stable_id = ?');
  }

  final sqlite.Database _db;
  late final sqlite.PreparedStatement _stmt;

  @override
  PreviousRecordState? lookup(String stableId) {
    final rows = _stmt.select([stableId]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return PreviousRecordState(
      contentFingerprint: row.columnAt(0) as String,
      updateHistory:
          updateHistoryFromJson(jsonDecode(row.columnAt(1) as String) as List),
    );
  }

  void close() {
    _stmt.dispose();
    _db.dispose();
  }
}
