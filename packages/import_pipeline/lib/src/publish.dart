import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
// KnowledgeDatabase is not part of the lexicon_data public barrel; the
// pipeline uses it only to create the release schema.
// ignore: implementation_imports
import 'package:lexicon_data/src/knowledge/knowledge_database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'example_linker.dart';
import 'form_linker.dart';
import 'model.dart';
import 'pipeline.dart';
import 'record_schema.dart';
import 'stages.dart';

/// Inputs of the Publish stage. Everything that ends up in the output comes
/// from here or from the records, never from the wall clock (Requirement 4.9).
final class PublishConfig {
  PublishConfig({
    required this.outputDirectory,
    required this.version,
    required this.publishedAt,
    Map<String, String> idRemap = const {},
    this.sentenceCap = 5,
    this.segmentation = const {},
  }) : idRemap = Map.unmodifiable(idRemap) {
    if (sentenceCap < 1) {
      throw ArgumentError.value(sentenceCap, 'sentenceCap', 'must be at least 1');
    }
  }

  /// Most corpus sentences linked to one lexeme per source (PM-1
  /// Requirement 3.5).
  final int sentenceCap;

  /// Zipf values by Word for languages written without spaces, used to
  /// segment their corpus sentences (chinese-language D7; build config
  /// `"segmentation": {"zh": "<wordfreq file>"}`).
  final Map<String, Map<String, double>> segmentation;

  final Directory outputDirectory;

  /// Dataset_Release version, e.g. `2024.06.01`.
  final String version;

  /// Release timestamp, supplied by the caller.
  final DateTime publishedAt;

  /// Old Stable_Identifier -> new Stable_Identifier for records that were
  /// merged or re-keyed since the previous release (Requirement 3.10).
  final Map<String, String> idRemap;
}

/// Files and summary produced by Publish.
final class PublishResult {
  const PublishResult({
    required this.databaseFile,
    required this.manifestFile,
    required this.idRemapFile,
    required this.historyFile,
    required this.manifest,
  });

  final File databaseFile;
  final File manifestFile;
  final File idRemapFile;
  final File historyFile;

  /// Decoded `release_manifest.json`.
  final Map<String, Object?> manifest;

  String get checksum => manifest['checksum']! as String;
}

/// Orders records by Stable_Identifier (entity type as tie-break; identifiers
/// already embed it, so ties do not occur in practice).
List<PipelineRecord> sortByStableId(Iterable<PipelineRecord> records) {
  final keyed = [for (final r in records) (recordId(r).value, r)];
  keyed.sort((a, b) {
    final c = a.$1.compareTo(b.$1);
    return c != 0 ? c : a.$2.entityType.compareTo(b.$2.entityType);
  });
  return [for (final k in keyed) k.$2];
}

/// Publish stage as a [StageFunction]. Writes the release files and returns the
/// records sorted by Stable_Identifier. Use [publishRelease] for the result.
StageFunction publishStage(PublishConfig config, {void Function(PublishResult)? onPublished}) =>
    (records, context) async {
      final result = await publishRelease(records, config);
      onPublished?.call(result);
      return sortByStableId(records);
    };

String _safe(String version) => version.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

int _secs(DateTime t) => t.toUtc().millisecondsSinceEpoch ~/ 1000;

String _str(PipelineRecord r, String f) => r.fields[f]! as String;
String? _optStr(PipelineRecord r, String f) => r.fields[f] as String?;

/// Builds the Knowledge_Database file, `release_manifest.json`,
/// `id_remap.json` and `release_history.json` in [PublishConfig.outputDirectory].
Future<PublishResult> publishRelease(
    List<PipelineRecord> input, PublishConfig config) async {
  final records = sortByStableId(input);
  final ids = {for (final r in records) recordId(r).value};

  for (final e in config.idRemap.entries) {
    if (ids.contains(e.key)) {
      throw ArgumentError.value(
          e.key, 'idRemap', 'old identifier still exists in the release');
    }
    if (!ids.contains(e.value)) {
      throw ArgumentError.value(
          e.value, 'idRemap', 'new identifier is not in the release');
    }
  }

  final dir = config.outputDirectory..createSync(recursive: true);
  final base = 'knowledge_${_safe(config.version)}';
  final dbFile = File('${dir.path}${Platform.pathSeparator}$base.sqlite');
  for (final suffix in ['', '-journal', '-wal', '-shm']) {
    final f = File('${dbFile.path}$suffix');
    if (f.existsSync()) f.deleteSync();
  }

  await _createSchema(dbFile);
  final counts = _populate(dbFile, records, config);

  final checksum = sha256.convert(dbFile.readAsBytesSync()).toString();

  final manifest = <String, Object?>{
    'version': config.version,
    'schemaVersion': KnowledgeDatabase.knowledgeSchemaVersion,
    'formatVersion': KnowledgeDatabase.formatVersion,
    'databaseFile': dbFile.uri.pathSegments.last,
    'checksum': checksum,
    'checksumAlgorithm': 'sha256',
    'publishedAt': _secs(config.publishedAt),
    'counts': counts,
    'idRemap': _sortedMap(config.idRemap),
  };
  final json = const JsonEncoder.withIndent('  ');
  File sep(String n) => File('${dir.path}${Platform.pathSeparator}$n');
  final manifestFile = sep('release_manifest.json')
    ..writeAsStringSync('${json.convert(manifest)}\n');
  final remapFile = sep('id_remap.json')
    ..writeAsStringSync('${json.convert(_sortedMap(config.idRemap))}\n');
  final historyFile = sep('release_history.json')
    ..writeAsStringSync('${json.convert(_historySnapshot(records))}\n');

  return PublishResult(
    databaseFile: dbFile,
    manifestFile: manifestFile,
    idRemapFile: remapFile,
    historyFile: historyFile,
    manifest: manifest,
  );
}

Map<String, String> _sortedMap(Map<String, String> m) =>
    {for (final k in (m.keys.toList()..sort())) k: m[k]!};

Map<String, Object?> _historySnapshot(List<PipelineRecord> records) => {
      for (final r in records)
        recordId(r).value: {
          'fingerprint': contentFingerprint(r),
          'updateHistory': _historyJson(r.provenance.updateHistory),
        },
    };

List<Map<String, Object?>> _historyJson(List<ProvenanceUpdate> history) => [
      for (final u in history)
        {
          'datasetVersion': u.datasetVersion,
          'changeSummary': u.changeSummary,
          'timestamp': _secs(u.timestamp),
        },
    ];

/// JSON form of an update history, as stored in `source_record.update_history`
/// and in release history files.
List<Map<String, Object?>> updateHistoryToJson(List<ProvenanceUpdate> history) =>
    _historyJson(history);

/// Inverse of [updateHistoryToJson].
List<ProvenanceUpdate> updateHistoryFromJson(List<Object?> json) => [
      for (final m in json.cast<Map<Object?, Object?>>())
        ProvenanceUpdate(
          datasetVersion: m['datasetVersion']! as String,
          changeSummary: m['changeSummary']! as String,
          timestamp: DateTime.fromMillisecondsSinceEpoch(
              (m['timestamp']! as int) * 1000,
              isUtc: true),
        ),
    ];

/// Creates an empty Knowledge_Database schema in [file].
Future<void> createReleaseSchema(File file) => _createSchema(file);

/// Reads a `release_history.json` written by a previous run.
PreviousRelease readPreviousRelease(File file) {
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map) {
    throw const FormatException('release history must be a JSON object');
  }
  return PreviousRelease({
    for (final e in decoded.entries)
      e.key as String: PreviousRecordState(
        contentFingerprint: (e.value as Map)['fingerprint'] as String,
        updateHistory: [
          for (final h in (e.value as Map)['updateHistory'] as List)
            ProvenanceUpdate(
              datasetVersion: (h as Map)['datasetVersion'] as String,
              changeSummary: h['changeSummary'] as String,
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                  (h['timestamp'] as int) * 1000,
                  isUtc: true),
            ),
        ],
      ),
  });
}

Future<void> _createSchema(File file) async {
  // Drift creates the schema (and sets user_version) on first open.
  final db = KnowledgeDatabase(NativeDatabase(file));
  try {
    await db.customSelect('SELECT 1').get();
  } finally {
    await db.close();
  }
}

Map<String, int> _populate(
    File file, List<PipelineRecord> records, PublishConfig config) {
  final db = sqlite.sqlite3.open(file.path);
  final counts = <String, int>{
    for (final t in EntityTypes.all.toList()..sort()) t: 0,
  };
  try {
    db.execute('PRAGMA foreign_keys = OFF');
    db.execute('BEGIN');

    final languages = <String>{};
    void lang(String? c) {
      if (c != null) languages.add(c);
    }

    // Collect languages first so FK targets exist.
    for (final r in records) {
      lang(r.provenance.languageCode.tag);
      lang(_optStr(r, 'definitionLanguageCode'));
      lang(_optStr(r, 'targetLanguageCode'));
      lang(_optStr(r, 'languageCode'));
    }
    String canon(String raw) => switch (LanguageCode.parse(raw)) {
          Success(:final value) => value.tag,
          Failure() => raw,
        };
    final langCodes = {for (final l in languages) canon(l)}.toList()..sort();
    final insLang = db.prepare('INSERT INTO language (code, name) VALUES (?, ?)');
    for (final c in langCodes) {
      insLang.execute([c, c]);
    }
    insLang.dispose();

    final insSource = db.prepare(
        'INSERT OR IGNORE INTO source_record (id, source_name, license_id, '
        'attribution_text, language_code, import_timestamp, dataset_version, '
        'verification_status, content_origin, update_history) '
        'VALUES (?,?,?,?,?,?,?,?,?,?)');
    for (final r in records) {
      // A sentence pair has no row of its own and no source record.
      if (r.entityType == EntityTypes.sentenceTranslation) continue;
      final p = r.provenance;
      insSource.execute([
        _str(r, 'sourceRecordId'),
        p.sourceName,
        p.licenseId,
        p.attributionText,
        p.languageCode.tag,
        _secs(p.importTimestamp),
        p.datasetVersion,
        p.verificationStatus.name,
        p.contentOrigin.name,
        jsonEncode(_historyJson(p.updateHistory)),
      ]);
    }
    insSource.dispose();

    String lc(String? raw, String fallback) => canon(raw ?? fallback);

    final stmts = <String, sqlite.PreparedStatement>{
      EntityTypes.lexeme: db.prepare(
          'INSERT INTO lexeme (stable_id, lemma, folded_lemma, language_code, '
          'part_of_speech, source_record_id) VALUES (?,?,?,?,?,?)'),
      EntityTypes.wordSense: db.prepare(
          'INSERT INTO word_sense (stable_id, lexeme_id, definition_text, '
          'definition_language_code, sense_order, source_record_id) '
          'VALUES (?,?,?,?,?,?)'),
      EntityTypes.translation: db.prepare(
          'INSERT INTO translation (stable_id, word_sense_id, lexeme_id, '
          'sense_unknown, target_text, folded_target_text, '
          'target_language_code, source_record_id) VALUES (?,?,?,?,?,?,?,?)'),
      EntityTypes.pronunciation: db.prepare(
          'INSERT INTO pronunciation (stable_id, lexeme_id, ipa, region, '
          'audio_asset_ref, source_record_id) VALUES (?,?,?,?,?,?)'),
      EntityTypes.exampleSentence: db.prepare(
          'INSERT INTO example_sentence (stable_id, word_sense_id, lexeme_id, '
          'sentence_text, language_code, source_record_id) VALUES (?,?,?,?,?,?)'),
      EntityTypes.wordRelation: db.prepare(
          'INSERT INTO word_relation (stable_id, from_lexeme_id, to_lexeme_id, '
          'relation_type, source_record_id) VALUES (?,?,?,?,?)'),
      EntityTypes.corpusSentence: db.prepare(
          'INSERT INTO example_sentence (stable_id, word_sense_id, lexeme_id, '
          'sentence_text, language_code, source_record_id) '
          'VALUES (?,NULL,NULL,?,?,?)'),
      EntityTypes.sentenceTranslation: db.prepare(
          'INSERT OR IGNORE INTO example_translation (example_id, '
          'translation_example_id) VALUES (?,?)'),
    };
    ExampleLinker.createCorpusTable(db);
    FormLinker.createTables(db);
    createMetadataTable(db);
    final insFormSrc = db.prepare('INSERT INTO temp.form_src VALUES (?,?,?)');
    final insFormOf = db.prepare('INSERT INTO temp.form_of VALUES (?,?,?)');
    final insMeta =
        db.prepare('INSERT INTO temp.lexeme_meta_src VALUES (?,?,?,?)');
    final insAudio = db.prepare('INSERT INTO temp.lexeme_audio_src '
        '(lexeme_id, file, region, rank) VALUES (?,?,?,?)');
    final insCorpus = db.prepare(
        'INSERT INTO temp.corpus (example_id, corpus_order) VALUES (?,?)');
    final insLexemeFts = db.prepare(
        'INSERT INTO lexeme_fts (stable_id, lemma, folded_lemma) VALUES (?,?,?)');
    final insTransFts = db.prepare(
        'INSERT INTO translation_fts (stable_id, target_text, folded_text) '
        'VALUES (?,?,?)');
    final insDefFts = db.prepare(
        'INSERT INTO definition_fts (stable_id, definition_text) VALUES (?,?)');
    final insTrigram =
        db.prepare('INSERT INTO lemma_trigram (stable_id, lemma) VALUES (?,?)');

    for (final r in records) {
      final id = _str(r, 'stableId');
      final src = _str(r, 'sourceRecordId');
      final pl = r.provenance.languageCode.tag;
      if (counts.containsKey(r.entityType)) {
        counts[r.entityType] = counts[r.entityType]! + 1;
      }
      switch (r.entityType) {
        case EntityTypes.corpusSentence:
          stmts[r.entityType]!.execute(
              [id, _str(r, 'text'), lc(_optStr(r, 'languageCode'), pl), src]);
          insCorpus.execute([id, r.fields['corpusOrder']]);
        case EntityTypes.sentenceTranslation:
          stmts[r.entityType]!
              .execute([_str(r, 'fromSentenceId'), _str(r, 'toSentenceId')]);
        case EntityTypes.lexeme:
          final lemma = _str(r, 'lemma');
          final folded = _str(r, 'foldedLemma');
          stmts[r.entityType]!.execute(
              [id, lemma, folded, canon(pl), _optStr(r, 'partOfSpeech'), src]);
          insLexemeFts.execute([id, lemma, folded]);
          insTrigram.execute([id, lemma]);
          addLexemeExtras(r.fields, id,
              form: insFormSrc.execute,
              formOf: insFormOf.execute,
              meta: insMeta.execute,
              audio: insAudio.execute);
        case EntityTypes.wordSense:
          final def = _str(r, 'definitionText');
          stmts[r.entityType]!.execute([
            id,
            _str(r, 'lexemeId'),
            def,
            lc(_optStr(r, 'definitionLanguageCode'), pl),
            r.fields['senseOrder'],
            src,
          ]);
          insDefFts.execute([id, def]);
        case EntityTypes.translation:
          final senseId = _optStr(r, 'wordSenseId');
          final target = _str(r, 'targetText');
          final folded = _str(r, 'foldedTargetText');
          stmts[r.entityType]!.execute([
            id,
            senseId,
            _optStr(r, 'lexemeId'),
            senseId == null ? 1 : 0,
            target,
            folded,
            canon(_str(r, 'targetLanguageCode')),
            src,
          ]);
          insTransFts.execute([id, target, folded]);
        case EntityTypes.pronunciation:
          stmts[r.entityType]!.execute([
            id,
            _str(r, 'lexemeId'),
            _optStr(r, 'ipa'),
            _optStr(r, 'region'),
            _optStr(r, 'audioAssetReference'),
            src,
          ]);
        case EntityTypes.exampleSentence:
          stmts[r.entityType]!.execute([
            id,
            _optStr(r, 'wordSenseId'),
            _optStr(r, 'lexemeId'),
            _str(r, 'text'),
            lc(_optStr(r, 'languageCode'), pl),
            src,
          ]);
        case EntityTypes.wordRelation:
          stmts[r.entityType]!.execute([
            id,
            _str(r, 'fromLexemeId'),
            _str(r, 'toLexemeId'),
            _str(r, 'relationType'),
            src,
          ]);
      }
    }
    for (final s in [
      ...stmts.values,
      insLexemeFts,
      insTransFts,
      insDefFts,
      insTrigram,
      insCorpus,
      insFormSrc,
      insFormOf,
      insMeta,
      insAudio,
    ]) {
      s.dispose();
    }

    // Vocabulary selection: forms first, so corpus sentences link through
    // them. PM-1: link corpus sentences, drop the unlinked ones, check
    // integrity.
    final formStats = const FormLinker().run(db);
    final link = ExampleLinker(
            sentenceCap: config.sentenceCap,
            segmentation: config.segmentation)
        .run(db);
    checkReleaseIntegrity(db);
    counts['lexemeForm'] = formStats.forms;
    counts['formOfUnresolved'] = formStats.formOfUnresolved;
    counts['sourceRecordsUnreferencedDropped'] =
        deleteUnreferencedSourceRecords(db);
    final metadata = File('${file.parent.path}${Platform.pathSeparator}'
        '$releaseMetadataFileName');
    if (metadata.existsSync()) metadata.deleteSync();
    writeReleaseMetadata(db, metadata.path);
    counts[EntityTypes.exampleSentence] = db
        .select('SELECT count(*) FROM example_sentence')
        .first
        .values
        .first as int;
    counts['exampleLink'] = link.links;
    counts['exampleTranslation'] = link.translations;
    counts['corpusSentencesDropped'] = link.droppedSentences;

    // The release row cannot hold the file's own SHA-256, so it holds a digest
    // of the sorted record fingerprints; the file hash is in the manifest.
    final digest = sha256.convert(utf8.encode([
      for (final r in records) '${_str(r, 'stableId')}:${contentFingerprint(r)}'
    ].join('\n')));
    db.execute(
        'INSERT INTO dataset_release (version, checksum, published_at) '
        'VALUES (?,?,?)',
        [config.version, digest.toString(), _secs(config.publishedAt)]);
    for (final e in _sortedMap(config.idRemap).entries) {
      db.execute(
          'INSERT INTO id_remap (old_stable_id, new_stable_id, '
          'dataset_release_version) VALUES (?,?,?)',
          [e.key, e.value, config.version]);
    }

    counts['sourceRecord'] =
        db.select('SELECT count(*) FROM source_record').first.values.first as int;
    counts['language'] = langCodes.length;
    counts['idRemap'] = config.idRemap.length;

    db.execute('COMMIT');
    db.execute("INSERT INTO lexeme_fts(lexeme_fts) VALUES ('optimize')");
    db.execute("INSERT INTO translation_fts(translation_fts) VALUES ('optimize')");
    db.execute("INSERT INTO definition_fts(definition_fts) VALUES ('optimize')");
    db.execute("INSERT INTO lemma_trigram(lemma_trigram) VALUES ('optimize')");
    db.execute('PRAGMA journal_mode = DELETE');
    db.execute('VACUUM');
  } finally {
    db.dispose();
  }
  return {for (final k in counts.keys.toList()..sort()) k: counts[k]!};
}
