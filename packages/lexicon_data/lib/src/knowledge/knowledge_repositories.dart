import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show QueryRow, Variable;
import 'package:lexicon_core/lexicon_core.dart';

import '../pack/pack_source.dart' show fallbackPackSources, readPackSources;
import 'knowledge_database.dart' show KnowledgeDatabase;

/// Implementations of the `lexicon_core` knowledge repositories over the
/// read-only [KnowledgeDatabase].
///
/// Queries are plain SQL and rows are mapped straight to `lexicon_core`
/// entities, so no Drift type crosses the package boundary (Requirement 16.2).
/// Translations keep the sense-level / lexeme-level distinction
/// (Requirements 1.4, 1.5).
final class KnowledgeRepositories {
  KnowledgeRepositories._(this._db)
      : lexemes = _LexemeRepositoryImpl(_db),
        wordSenses = _WordSenseRepositoryImpl(_db),
        translations = _TranslationRepositoryImpl(_db),
        pronunciations = _PronunciationRepositoryImpl(_db),
        examples = _ExampleRepositoryImpl(_db),
        wordRelations = _WordRelationRepositoryImpl(_db);

  final KnowledgeDatabase _db;

  final LexemeRepository lexemes;
  final WordSenseRepository wordSenses;
  final TranslationRepository translations;
  final PronunciationRepository pronunciations;
  final ExampleRepository examples;
  final WordRelationRepository wordRelations;

  /// Wraps an already constructed database, verifying it is usable.
  /// Returns [DatabaseOpenError] instead of throwing (Requirement 18.10).
  static Future<Result<KnowledgeRepositories, DatabaseOpenError>> fromDatabase(
      KnowledgeDatabase db) async {
    try {
      await db.customSelect('SELECT 1 FROM lexeme LIMIT 1').get();
      return Success(KnowledgeRepositories._(db));
    } catch (e) {
      try {
        await db.close();
      } catch (_) {}
      return Failure(DatabaseOpenError(
          'Could not read Knowledge_Database: ${e.runtimeType}'));
    }
  }

  /// Opens the Knowledge_Database [file] read-only.
  static Future<Result<KnowledgeRepositories, DatabaseOpenError>> openReadOnly(
      File file) async {
    final KnowledgeDatabase db;
    try {
      if (!file.existsSync()) {
        return Failure(DatabaseOpenError(
            'Knowledge_Database file not found: ${file.path}'));
      }
      db = KnowledgeDatabase.openReadOnly(file);
    } catch (e) {
      return Failure(DatabaseOpenError(
          'Could not open Knowledge_Database: ${e.runtimeType}'));
    }
    return fromDatabase(db);
  }

  Future<void> close() => _db.close();

  Future<bool>? _hasTranslationTable;
  Future<bool>? _hasLinkTable;

  /// The underlying database, for engines that query it directly (search).
  KnowledgeDatabase get database => _db;

  /// Identifiers of the translations of [exampleId] stored in this file,
  /// ordered. In a pack a target may live in another pack (a
  /// Soft_Reference), so the targets are not joined here. Used by
  /// `KnowledgePackSet`.
  Future<List<StableId>> exampleTranslationIds(StableId exampleId) async {
    if (!await (_hasTranslationTable ??=
        _db.hasTable('example_translation'))) {
      return const [];
    }
    final rows = await _query(
        _db,
        'SELECT translation_example_id FROM example_translation '
        'WHERE example_id = ? ORDER BY translation_example_id',
        [exampleId.value]);
    return [for (final r in rows) _id(r, 'translation_example_id')];
  }

  /// The example sentence row [id] as stored in this file, with the
  /// smallest lexeme it is linked to here, or null if absent. Used by
  /// `KnowledgePackSet`.
  Future<StoredExample?> storedExample(StableId id) async {
    final links = await (_hasLinkTable ??= _db.hasTable('example_link'));
    final rows = await _query(
        _db,
        'SELECT e.stable_id, e.word_sense_id, e.lexeme_id, e.sentence_text, '
        'e.language_code, e.source_record_id, '
        '${links ? '(SELECT l.lexeme_id FROM example_link l WHERE '
            'l.example_id = e.stable_id ORDER BY l.lexeme_id LIMIT 1)' : 'NULL'} '
        'AS linked_lexeme_id FROM example_sentence e WHERE e.stable_id = ?',
        [id.value]);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return (
      id: _id(r, 'stable_id'),
      wordSenseId: _idOrNull(r, 'word_sense_id'),
      lexemeId: _idOrNull(r, 'lexeme_id'),
      linkedLexemeId: _idOrNull(r, 'linked_lexeme_id'),
      text: r.read<String>('sentence_text'),
      languageCode: _lang(r, 'language_code'),
      sourceRecordId: _id(r, 'source_record_id'),
    );
  }

  /// Every distinct lemma of [language] that contains a space, i.e. the
  /// multiword headwords (phrasal verbs, compounds, Vietnamese multi-syllable
  /// words). Tokenizers use them to keep such expressions as one token
  /// (Requirement 6.4). One covering-index scan of the language's lexemes.
  /// With [maxWords], longer expressions (which a tokenizer limited to that
  /// many words could never match) are left out.
  Future<List<String>> multiwordLemmas(LanguageCode language,
      {int? maxWords}) async {
    final rows = await _db.customSelect(
        "SELECT DISTINCT lemma FROM lexeme WHERE language_code = ? "
        "AND instr(lemma, ' ') > 0"
        "${maxWords == null ? '' : " AND length(lemma) - length(replace(lemma, ' ', '')) < ?"}",
        variables: [
          Variable(language.tag),
          if (maxWords != null) Variable(maxWords),
        ]).get();
    return [for (final r in rows) r.read<String>('lemma')];
  }

  /// Distinct single-word lemmas of [language] with at least [minLength]
  /// characters, for the German compound splitter (german-language D4).
  Future<List<String>> singleWordLemmas(LanguageCode language,
      {int minLength = 1}) async {
    final rows = await _db.customSelect(
        'SELECT DISTINCT lemma FROM lexeme WHERE language_code = ? '
        "AND instr(lemma, ' ') = 0 AND length(lemma) >= ?",
        variables: [Variable(language.tag), Variable(minLength)]).get();
    return [for (final r in rows) r.read<String>('lemma')];
  }

  Future<bool>? _hasAudioTable;

  /// The pronunciation recordings of [lexemeId] in this file (an audio pack,
  /// pm-2-audio D8), in pack order. Empty for a file without `audio_clip`.
  Future<List<AudioClip>> audioClips(StableId lexemeId) async {
    if (!await (_hasAudioTable ??= _db.hasTable('audio_clip'))) {
      return const [];
    }
    final rows = await _query(
        _db,
        'SELECT c.media_asset_id, c.region, c.duration_ms, c.data, '
        'm.media_type, m.license_id, m.attribution_text, m.source_reference '
        'FROM audio_clip c JOIN media_asset m ON m.id = c.media_asset_id '
        'WHERE c.lexeme_id = ? ORDER BY c.rank, c.media_asset_id',
        [lexemeId.value]);
    return [
      for (final r in rows)
        AudioClip(
          mediaAssetId: r.read<String>('media_asset_id'),
          lexemeId: lexemeId,
          bytes: r.read<Uint8List>('data'),
          mimeType: r.read<String>('media_type'),
          region: r.readNullable<String>('region'),
          durationMs: r.readNullable<int>('duration_ms'),
          licenseId: r.read<String>('license_id'),
          credit: r.read<String>('attribution_text'),
          sourceReference: r.read<String>('source_reference'),
        ),
    ];
  }

  /// The sources of this file with their licenses and credits
  /// (release-readiness R2): its `pack_source` rows, or, for a file without
  /// them, what `source_attribution` and `media_asset` give.
  Future<List<DataSource>> dataSources() async {
    Future<List<Map<String, Object?>>> q(String sql,
            [List<Object?> args = const []]) async =>
        [
          for (final r in await _query(
              _db, sql, [for (final a in args) a!]))
            r.data,
        ];
    final listed = await readPackSources(q);
    return listed.isNotEmpty ? listed : fallbackPackSources(q);
  }

  Future<bool>? _hasIllustrationTable;

  /// The pictures of [lexemeId] in this file (a media pack, media design
  /// M6), by rank. Empty for a file without `illustration`.
  Future<List<Illustration>> illustrations(StableId lexemeId) async {
    if (!await (_hasIllustrationTable ??= _db.hasTable('illustration'))) {
      return const [];
    }
    final rows = await _query(
        _db,
        'SELECT i.media_asset_id, i.rank, d.data, m.media_type, '
        'm.license_id, m.attribution_text, m.source_reference '
        'FROM illustration i JOIN media_asset m ON m.id = i.media_asset_id '
        'JOIN media_data d ON d.media_asset_id = i.media_asset_id '
        'WHERE i.lexeme_id = ? ORDER BY i.rank, i.media_asset_id',
        [lexemeId.value]);
    return [
      for (final r in rows)
        Illustration(
          mediaAssetId: r.read<String>('media_asset_id'),
          lexemeId: lexemeId,
          bytes: r.read<Uint8List>('data'),
          mediaType: r.read<String>('media_type'),
          rank: r.read<int>('rank'),
          licenseId: r.read<String>('license_id'),
          credit: r.read<String>('attribution_text'),
          sourceReference: r.read<String>('source_reference'),
        ),
    ];
  }

  /// Words and Traditional spellings of [language] in `word_frequency`
  /// (pack format 5, chinese-language D5) with their Zipf values, null for
  /// a Word without one. Empty for a file without the table.
  Future<Map<String, double?>> wordFrequencies(LanguageCode language) async {
    if (!await _db.hasTable('word_frequency')) return const {};
    final rows = await _db.customSelect(
        'SELECT word, zipf FROM word_frequency WHERE language_code = ?',
        variables: [Variable(language.tag)]).get();
    return {
      for (final r in rows) r.read<String>('word'): r.read<double?>('zipf'),
    };
  }

  /// Sense-level translations of [sourceLanguage] senses whose target text
  /// is exactly [targetText] in [targetLanguage] ("house" → "Haus"), for
  /// indirect translations (german-language D7). Candidates come from
  /// `translation_fts`; at most [limit], ordered by stable id.
  Future<List<Translation>> translationsWithTarget(
      String targetText, LanguageCode targetLanguage,
      {required LanguageCode sourceLanguage, int limit = 200}) async {
    final phrase = targetText.trim();
    if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(phrase)) {
      return const [];
    }
    final match = 'target_text:"${phrase.replaceAll('"', '""')}"';
    final rows = await _query(
        _db,
        'SELECT t.stable_id, t.word_sense_id, t.lexeme_id, t.sense_unknown, '
        't.target_text, t.target_language_code, t.source_record_id '
        'FROM (SELECT stable_id FROM translation_fts '
        'WHERE translation_fts MATCH ? LIMIT 5000) m '
        'JOIN translation t ON t.stable_id = m.stable_id '
        'JOIN word_sense ws ON ws.stable_id = t.word_sense_id '
        'JOIN lexeme l ON l.stable_id = ws.lexeme_id '
        'WHERE t.sense_unknown = 0 AND t.target_text = ? '
        'AND t.target_language_code = ? AND l.language_code = ? '
        'ORDER BY t.stable_id LIMIT ?',
        [match, phrase, targetLanguage.tag, sourceLanguage.tag, limit]);
    return rows.map(_TranslationRepositoryImpl._mapRow).toList();
  }
}

/// An `example_sentence` row with the smallest lexeme linked to it in one
/// file (see [KnowledgeRepositories.storedExample]).
typedef StoredExample = ({
  StableId id,
  StableId? wordSenseId,
  StableId? lexemeId,
  StableId? linkedLexemeId,
  String text,
  LanguageCode languageCode,
  StableId sourceRecordId,
});

// ---------------------------------------------------------------------------
// Row mapping helpers
// ---------------------------------------------------------------------------

Future<List<QueryRow>> _query(
    KnowledgeDatabase db, String sql, List<Object> args) {
  return db
      .customSelect(sql, variables: [for (final a in args) Variable(a)]).get();
}

StableId _id(QueryRow r, String col) => StableId(r.read<String>(col));

StableId? _idOrNull(QueryRow r, String col) {
  final v = r.readNullable<String>(col);
  return v == null ? null : StableId(v);
}

LanguageCode _lang(QueryRow r, String col) => LanguageCode(r.read<String>(col));

/// Whether a database has any `media_link` row, read once per database.
/// A Knowledge_Database is read-only once opened, and no release so far
/// links media this way (media packs use `illustration`), so this saves one
/// query per Lexeme and WordSense read: 86 of the 140 statements of the
/// German lookup of "mit" on the 2026.12.18 packs.
final _hasMediaLinks = Expando<Future<bool>>();

Future<bool> _anyMediaLink(KnowledgeDatabase db) async =>
    (await _query(db, 'SELECT 1 FROM media_link LIMIT 1', const []))
        .isNotEmpty;

Future<List<MediaAsset>> _media(KnowledgeDatabase db, StableId entity) async {
  if (!await (_hasMediaLinks[db] ??= _anyMediaLink(db))) return const [];
  final rows = await _query(
      db,
      'SELECT a.id, a.media_type, a.license_id, a.attribution_text, '
      'a.source_reference FROM media_link l '
      'JOIN media_asset a ON a.id = l.media_asset_id '
      'WHERE l.entity_stable_id = ? ORDER BY a.id',
      [entity.value]);
  return [
    for (final r in rows)
      MediaAsset(
        id: _id(r, 'id'),
        mediaType: r.read<String>('media_type'),
        licenseId: r.read<String>('license_id'),
        attributionText: r.read<String>('attribution_text'),
        sourceReference: r.read<String>('source_reference'),
      )
  ];
}

const _lexemeCols = 'stable_id, lemma, language_code, part_of_speech, '
    'source_record_id';

Future<Lexeme> _toLexeme(KnowledgeDatabase db, QueryRow r) async {
  final id = _id(r, 'stable_id');
  return Lexeme(
    id: id,
    lemma: r.read<String>('lemma'),
    languageCode: _lang(r, 'language_code'),
    partOfSpeech: r.readNullable<String>('part_of_speech') ?? '',
    sourceRecordId: _id(r, 'source_record_id'),
    media: await _media(db, id),
  );
}

Future<List<Lexeme>> _toLexemes(KnowledgeDatabase db, List<QueryRow> rows) =>
    Future.wait([for (final r in rows) _toLexeme(db, r)]);

T _enumByName<T extends Enum>(List<T> values, String name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

DateTime _timestamp(Object? raw) {
  // Unix seconds, matching Drift's default DateTime storage.
  if (raw is int) {
    return DateTime.fromMillisecondsSinceEpoch(raw * 1000, isUtc: true);
  }
  if (raw is String) {
    return DateTime.tryParse(raw)?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
  return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

List<ProvenanceUpdate> _parseHistory(String json) {
  try {
    final decoded = jsonDecode(json);
    if (decoded is! List) return const [];
    return [
      for (final e in decoded)
        if (e is Map)
          ProvenanceUpdate(
            datasetVersion: '${e['datasetVersion'] ?? ''}',
            changeSummary: '${e['changeSummary'] ?? ''}',
            timestamp: _timestamp(e['timestamp']),
          )
    ];
  } on FormatException {
    return const [];
  }
}

// ---------------------------------------------------------------------------
// Implementations
// ---------------------------------------------------------------------------

final class _LexemeRepositoryImpl implements LexemeRepository {
  _LexemeRepositoryImpl(this._db);
  final KnowledgeDatabase _db;

  @override
  Future<Lexeme?> getById(StableId id) async {
    final rows = await _query(
        _db, 'SELECT $_lexemeCols FROM lexeme WHERE stable_id = ?', [id.value]);
    return rows.isEmpty ? null : _toLexeme(_db, rows.first);
  }

  @override
  Future<List<Lexeme>> findByLemma(String lemma,
      {LanguageCode? languageCode}) async {
    final rows = await _query(
        _db,
        'SELECT $_lexemeCols FROM lexeme WHERE lemma = ?'
        '${languageCode == null ? '' : ' AND language_code = ?'} '
        'ORDER BY stable_id',
        [lemma, if (languageCode != null) languageCode.tag]);
    return _toLexemes(_db, rows);
  }

  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async {
    final rows = await _query(
        _db,
        'SELECT f.stable_id, f.lexeme_id, f.form_text, f.kind, '
        'l.source_record_id FROM lexeme_form f '
        'JOIN lexeme l ON l.stable_id = f.lexeme_id '
        'WHERE f.lexeme_id = ? ORDER BY f.stable_id',
        [lexemeId.value]);
    return [
      for (final r in rows)
        LexemeForm(
          id: _id(r, 'stable_id'),
          lexemeId: _id(r, 'lexeme_id'),
          formText: r.read<String>('form_text'),
          kind: _enumByName(LexemeFormKind.values, r.read<String>('kind'),
              LexemeFormKind.lemma),
          sourceRecordId: _id(r, 'source_record_id'),
        )
    ];
  }

  @override
  Future<List<Lexeme>> findByForm(String formText,
      {LanguageCode? languageCode}) async {
    final rows = await _query(
        _db,
        'SELECT DISTINCT l.stable_id, l.lemma, l.language_code, '
        'l.part_of_speech, l.source_record_id FROM lexeme_form f '
        'JOIN lexeme l ON l.stable_id = f.lexeme_id '
        'WHERE f.form_text = ?'
        '${languageCode == null ? '' : ' AND l.language_code = ?'} '
        'ORDER BY l.stable_id',
        [formText, if (languageCode != null) languageCode.tag]);
    return _toLexemes(_db, rows);
  }

  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) async {
    final rows = await _query(_db, 'SELECT * FROM source_record WHERE id = ?',
        [sourceRecordId.value]);
    if (rows.isEmpty) return null;
    final r = rows.first;
    final origin = _enumByName(ContentOrigin.values,
        r.read<String>('content_origin'), ContentOrigin.imported);
    var status = _enumByName(VerificationStatus.values,
        r.read<String>('verification_status'), VerificationStatus.unverified);
    // Stored data must not break the AI-generated rule (Requirement 2.6).
    if (origin == ContentOrigin.aiGenerated &&
        status == VerificationStatus.humanVerified) {
      status = VerificationStatus.needsReview;
    }
    var attribution = r.read<String>('attribution_text');
    if (attribution.isEmpty) {
      // Pack format 4: the text shared by the whole source is stored once.
      if (await _db.hasTable('source_attribution')) {
        final a = await _query(
            _db,
            'SELECT attribution_text FROM source_attribution WHERE '
            'source_name = ? AND dataset_version = ? AND license_id = ? AND '
            'language_code = ?',
            [
              r.read<String>('source_name'),
              r.read<String>('dataset_version'),
              r.read<String>('license_id'),
              r.read<String>('language_code'),
            ]);
        if (a.isNotEmpty) attribution = a.first.read<String>('attribution_text');
      }
    }
    return SourceRecord(
      id: _id(r, 'id'),
      provenance: ProvenanceRecord(
        sourceName: r.read<String>('source_name'),
        licenseId: r.read<String>('license_id'),
        attributionText: attribution,
        languageCode: _lang(r, 'language_code'),
        importTimestamp: _timestamp(r.read<int>('import_timestamp')),
        datasetVersion: r.read<String>('dataset_version'),
        verificationStatus: status,
        contentOrigin: origin,
        updateHistory: _parseHistory(r.read<String>('update_history')),
      ),
    );
  }
}

final class _WordSenseRepositoryImpl implements WordSenseRepository {
  _WordSenseRepositoryImpl(this._db);
  final KnowledgeDatabase _db;

  static const _cols = 'stable_id, lexeme_id, definition_text, '
      'definition_language_code, sense_order, source_record_id';

  Future<WordSense> _map(QueryRow r) async {
    final id = _id(r, 'stable_id');
    return WordSense(
      id: id,
      lexemeId: _id(r, 'lexeme_id'),
      definitionText: r.read<String>('definition_text'),
      definitionLanguageCode: _lang(r, 'definition_language_code'),
      senseOrder: r.read<int>('sense_order'),
      sourceRecordId: _id(r, 'source_record_id'),
      media: await _media(_db, id),
    );
  }

  @override
  Future<WordSense?> getById(StableId id) async {
    final rows = await _query(
        _db, 'SELECT $_cols FROM word_sense WHERE stable_id = ?', [id.value]);
    return rows.isEmpty ? null : _map(rows.first);
  }

  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async {
    final rows = await _query(
        _db,
        'SELECT $_cols FROM word_sense WHERE lexeme_id = ? '
        'ORDER BY sense_order, stable_id',
        [lexemeId.value]);
    return Future.wait([for (final r in rows) _map(r)]);
  }
}

final class _TranslationRepositoryImpl implements TranslationRepository {
  _TranslationRepositoryImpl(this._db);
  final KnowledgeDatabase _db;

  static const _cols = 'stable_id, word_sense_id, lexeme_id, sense_unknown, '
      'target_text, target_language_code, source_record_id';

  Translation _map(QueryRow r) => _mapRow(r);

  static Translation _mapRow(QueryRow r) => Translation(
        id: _id(r, 'stable_id'),
        wordSenseId: _idOrNull(r, 'word_sense_id'),
        // Sense-level rows may also carry a lexeme_id; the entity links to
        // exactly one target, so honour the sense link.
        lexemeId: r.read<int>('sense_unknown') == 1
            ? _idOrNull(r, 'lexeme_id')
            : null,
        senseUnknown: r.read<int>('sense_unknown') == 1,
        targetText: r.read<String>('target_text'),
        targetLanguageCode: _lang(r, 'target_language_code'),
        sourceRecordId: _id(r, 'source_record_id'),
      );

  @override
  Future<List<Translation>> getByWordSense(StableId wordSenseId) async {
    final rows = await _query(
        _db,
        'SELECT $_cols FROM translation WHERE word_sense_id = ? '
        'AND sense_unknown = 0 ORDER BY stable_id',
        [wordSenseId.value]);
    return rows.map(_map).toList();
  }

  @override
  Future<List<Translation>> getByLexeme(StableId lexemeId) async {
    final rows = await _query(
        _db,
        'SELECT $_cols FROM translation WHERE lexeme_id = ? '
        'AND sense_unknown = 1 ORDER BY stable_id',
        [lexemeId.value]);
    return rows.map(_map).toList();
  }
}

final class _PronunciationRepositoryImpl implements PronunciationRepository {
  _PronunciationRepositoryImpl(this._db);
  final KnowledgeDatabase _db;

  static const _cols = 'stable_id, lexeme_id, lexeme_form_id, ipa, region, '
      'audio_asset_ref, source_record_id';

  /// Rows without IPA cannot form a valid [Pronunciation] and are skipped.
  List<Pronunciation> _mapAll(List<QueryRow> rows) => [
        for (final r in rows)
          if ((r.readNullable<String>('ipa') ?? '').trim().isNotEmpty)
            Pronunciation(
              id: _id(r, 'stable_id'),
              lexemeId: _idOrNull(r, 'lexeme_id'),
              lexemeFormId: _idOrNull(r, 'lexeme_form_id'),
              ipa: r.read<String>('ipa'),
              region: r.readNullable<String>('region'),
              audioAssetReference: r.readNullable<String>('audio_asset_ref'),
              sourceRecordId: _id(r, 'source_record_id'),
            )
      ];

  @override
  Future<List<Pronunciation>> getByLexeme(StableId lexemeId) async =>
      _mapAll(await _query(
          _db,
          'SELECT $_cols FROM pronunciation WHERE lexeme_id = ? '
          'ORDER BY stable_id',
          [lexemeId.value]));

  @override
  Future<List<Pronunciation>> getByLexemeForm(StableId lexemeFormId) async =>
      _mapAll(await _query(
          _db,
          'SELECT $_cols FROM pronunciation WHERE lexeme_form_id = ? '
          'ORDER BY stable_id',
          [lexemeFormId.value]));
}

final class _ExampleRepositoryImpl implements ExampleRepository {
  _ExampleRepositoryImpl(this._db);
  final KnowledgeDatabase _db;

  static const _cols = 'stable_id, word_sense_id, lexeme_id, sentence_text, '
      'language_code, source_record_id';

  List<ExampleSentence> _mapAll(List<QueryRow> rows) => [
        for (final r in rows)
          ExampleSentence(
            id: _id(r, 'stable_id'),
            wordSenseId: _idOrNull(r, 'word_sense_id'),
            lexemeId: _idOrNull(r, 'lexeme_id'),
            text: r.read<String>('sentence_text'),
            languageCode: _lang(r, 'language_code'),
            sourceRecordId: _id(r, 'source_record_id'),
          )
      ];

  @override
  Future<List<ExampleSentence>> getByWordSense(StableId wordSenseId) async =>
      _mapAll(await _query(
          _db,
          'SELECT $_cols FROM example_sentence WHERE word_sense_id = ? '
          'ORDER BY stable_id',
          [wordSenseId.value]));

  // Format 2 tables (PM-1) are optional: a format 1 release lacks them.
  Future<bool>? _hasLinks;
  Future<bool>? _hasTranslations;

  /// Examples whose `lexeme_id` is [lexemeId] (ordered by identifier), then
  /// corpus sentences linked to it through `example_link` (ordered by link
  /// rank). Linked sentences are returned with `lexemeId` set to
  /// [lexemeId] and no sense (PM-1 Requirement 6.1, 6.3).
  @override
  Future<List<ExampleSentence>> getByLexeme(StableId lexemeId) async {
    final own = _mapAll(await _query(
        _db,
        'SELECT $_cols FROM example_sentence WHERE lexeme_id = ? '
        'ORDER BY stable_id',
        [lexemeId.value]));
    if (!await (_hasLinks ??= _db.hasTable('example_link'))) return own;
    final linked = await _query(
        _db,
        'SELECT e.stable_id, e.sentence_text, e.language_code, '
        'e.source_record_id FROM example_link l '
        'JOIN example_sentence e ON e.stable_id = l.example_id '
        'WHERE l.lexeme_id = ? ORDER BY l.rank, l.example_id',
        [lexemeId.value]);
    final seen = {for (final e in own) e.id};
    return [
      ...own,
      for (final r in linked)
        if (!seen.contains(_id(r, 'stable_id')))
          ExampleSentence(
            id: _id(r, 'stable_id'),
            lexemeId: lexemeId,
            text: r.read<String>('sentence_text'),
            languageCode: _lang(r, 'language_code'),
            sourceRecordId: _id(r, 'source_record_id'),
          ),
    ];
  }

  /// Translations of [exampleId] as example sentences in their own
  /// language, ordered by identifier. Empty for a format 1 release.
  @override
  Future<List<ExampleSentence>> getTranslations(StableId exampleId) async {
    if (!await (_hasTranslations ??= _db.hasTable('example_translation'))) {
      return const [];
    }
    final rows = await _query(
        _db,
        'SELECT e.stable_id, e.word_sense_id, e.lexeme_id, e.sentence_text, '
        'e.language_code, e.source_record_id, '
        '(SELECT l.lexeme_id FROM example_link l WHERE l.example_id = '
        'e.stable_id ORDER BY l.lexeme_id LIMIT 1) AS linked_lexeme_id '
        'FROM example_translation t '
        'JOIN example_sentence e ON e.stable_id = t.translation_example_id '
        'WHERE t.example_id = ? ORDER BY e.stable_id',
        [exampleId.value]);
    return [
      for (final r in rows)
        // A published sentence always has a sense, a lexeme or a link (the
        // release integrity check); skip anything else rather than fail.
        if ((_idOrNull(r, 'word_sense_id') ??
                _idOrNull(r, 'lexeme_id') ??
                _idOrNull(r, 'linked_lexeme_id')) !=
            null)
          ExampleSentence(
            id: _id(r, 'stable_id'),
            wordSenseId: _idOrNull(r, 'word_sense_id'),
            lexemeId:
                _idOrNull(r, 'lexeme_id') ?? _idOrNull(r, 'linked_lexeme_id'),
            text: r.read<String>('sentence_text'),
            languageCode: _lang(r, 'language_code'),
            sourceRecordId: _id(r, 'source_record_id'),
          ),
    ];
  }
}

final class _WordRelationRepositoryImpl implements WordRelationRepository {
  _WordRelationRepositoryImpl(this._db);
  final KnowledgeDatabase _db;

  @override
  Future<List<WordRelation>> getFromLexeme(StableId lexemeId,
      {WordRelationType? type}) async {
    final rows = await _query(
        _db,
        'SELECT stable_id, from_lexeme_id, to_lexeme_id, relation_type, '
        'source_record_id FROM word_relation WHERE from_lexeme_id = ?'
        '${type == null ? '' : ' AND relation_type = ?'} ORDER BY stable_id',
        [lexemeId.value, if (type != null) type.name]);
    return [
      for (final r in rows)
        WordRelation(
          id: _id(r, 'stable_id'),
          fromLexemeId: _id(r, 'from_lexeme_id'),
          toLexemeId: _id(r, 'to_lexeme_id'),
          type: _enumByName(WordRelationType.values,
              r.read<String>('relation_type'), WordRelationType.related),
          sourceRecordId: _id(r, 'source_record_id'),
        )
    ];
  }
}
