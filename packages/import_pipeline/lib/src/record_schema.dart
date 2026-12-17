import 'package:lexicon_core/lexicon_core.dart';

import 'identifiers.dart';
import 'model.dart';

/// Entity type names carried in [RawRecord.entityType].
abstract final class EntityTypes {
  static const lexeme = 'lexeme';
  static const wordSense = 'wordSense';
  static const translation = 'translation';
  static const pronunciation = 'pronunciation';
  static const exampleSentence = 'exampleSentence';
  static const wordRelation = 'wordRelation';

  /// A sentence without a lexeme reference (PM-1). The publisher links it to
  /// lexemes after every source is staged; it is published as an
  /// `example_sentence` row only when it receives at least one link.
  static const corpusSentence = 'corpusSentence';

  /// A translation pair of two corpus sentences (PM-1), published as an
  /// `example_translation` row when both sentences are published.
  static const sentenceTranslation = 'sentenceTranslation';

  /// Entity types counted in the release manifest under their own name.
  static const all = {
    lexeme,
    wordSense,
    translation,
    pronunciation,
    exampleSentence,
    wordRelation,
  };
}

/// Reference fields (by source record key) and the entity type each points to.
/// Enrich resolves each `xKey` field to an `xId` Stable_Identifier field.
const Map<String, String> referenceFields = {
  'lexemeKey': EntityTypes.lexeme,
  'wordSenseKey': EntityTypes.wordSense,
  'fromLexemeKey': EntityTypes.lexeme,
  'toLexemeKey': EntityTypes.lexeme,
  'fromSentenceKey': EntityTypes.corpusSentence,
  'toSentenceKey': EntityTypes.corpusSentence,
};

/// Pipeline-only value built by Validate for a [EntityTypes.corpusSentence].
final class CorpusSentence {
  const CorpusSentence({
    required this.id,
    required this.text,
    required this.languageCode,
    required this.corpusOrder,
    required this.sourceRecordId,
  });

  final StableId id;
  final String text;
  final LanguageCode languageCode;

  /// Position in the source corpus (Tatoeba: the sentence id); ranks
  /// candidates when a lexeme has more sentences than the cap.
  final int corpusOrder;
  final StableId sourceRecordId;
}

/// Pipeline-only value built by Validate for a
/// [EntityTypes.sentenceTranslation].
final class SentenceTranslation {
  const SentenceTranslation({required this.fromId, required this.toId});

  final StableId fromId;
  final StableId toId;
}

/// Name of the Stable_Identifier field Enrich writes for reference field [keyField].
String idFieldFor(String keyField) =>
    '${keyField.substring(0, keyField.length - 3)}Id';

/// Fields written by Enrich. They are derived, so they are excluded from the
/// content fingerprint used for update-history detection.
final Set<String> derivedFields = {
  'stableId',
  'sourceRecordId',
  'foldedLemma',
  'foldedTargetText',
  for (final k in referenceFields.keys) idFieldFor(k),
  // Commons recordings of a lexeme (pm-2-audio D4) live in the release
  // metadata, not in the record; adding them must not mark every lexeme
  // with audio as updated.
  'audio',
};

/// Stable_Identifier of [record] itself.
StableId recordId(PipelineRecord record) => stableIdFor(
    record.provenance.sourceName, record.entityType, record.sourceRecordKey);

/// Stable_Identifier of the record that [record] references through [keyField].
StableId referencedId(PipelineRecord record, String keyField, String key) =>
    stableIdFor(record.provenance.sourceName, referenceFields[keyField]!, key);

/// Stable_Identifier of the SourceRecord row behind [record].
StableId sourceRecordIdOf(PipelineRecord record) => stableIdFor(
    record.provenance.sourceName, 'sourceRecord', record.sourceRecordKey);

String? _optString(Map<String, Object?> f, String name) {
  final v = f[name];
  if (v == null) return null;
  if (v is! String) {
    throw ArgumentError.value(v, name, 'must be a string');
  }
  return v;
}

String _reqString(Map<String, Object?> f, String name) {
  final v = _optString(f, name);
  if (v == null) throw ArgumentError.value(null, name, 'is required');
  return v;
}

LanguageCode _language(String raw, String name) => switch (LanguageCode.parse(raw)) {
      Success(:final value) => value,
      Failure() =>
        throw ArgumentError.value(raw, name, 'is not a well-formed BCP 47 tag'),
    };

LanguageCode _reqLanguage(Map<String, Object?> f, String name) =>
    _language(_reqString(f, name), name);

LanguageCode _optLanguage(
        Map<String, Object?> f, String name, LanguageCode fallback) =>
    switch (_optString(f, name)) {
      null => fallback,
      final raw => _language(raw, name),
    };

StableId? _optRef(PipelineRecord r, String keyField) {
  final key = _optString(r.fields, keyField);
  return key == null ? null : referencedId(r, keyField, key);
}

StableId _reqRef(PipelineRecord r, String keyField) {
  final key = _reqString(r.fields, keyField);
  return referencedId(r, keyField, key);
}

/// Builds the `lexicon_core` entity for [r]. Throws [ArgumentError] naming the
/// violated constraint; Validate relies on this so the pipeline never carries a
/// second copy of the model rules (Requirement 4.4).
Object buildEntity(PipelineRecord r) {
  final f = r.fields;
  final id = recordId(r);
  final src = sourceRecordIdOf(r);
  final lang = r.provenance.languageCode;
  switch (r.entityType) {
    case EntityTypes.lexeme:
      final pos = _reqString(f, 'partOfSpeech');
      if (pos.trim().isEmpty) {
        throw ArgumentError.value(pos, 'partOfSpeech', 'must not be empty');
      }
      return Lexeme(
          id: id,
          lemma: _reqString(f, 'lemma'),
          languageCode: lang,
          partOfSpeech: pos,
          sourceRecordId: src);
    case EntityTypes.wordSense:
      final order = f['senseOrder'];
      if (order is! int) {
        throw ArgumentError.value(order, 'senseOrder', 'is required and must be an integer');
      }
      return WordSense(
          id: id,
          lexemeId: _reqRef(r, 'lexemeKey'),
          definitionText: _reqString(f, 'definitionText'),
          definitionLanguageCode: _optLanguage(f, 'definitionLanguageCode', lang),
          senseOrder: order,
          sourceRecordId: src);
    case EntityTypes.translation:
      final senseId = _optRef(r, 'wordSenseKey');
      final lexemeId = _optRef(r, 'lexemeKey');
      return Translation(
          id: id,
          wordSenseId: senseId,
          lexemeId: lexemeId,
          senseUnknown: senseId == null,
          targetText: _reqString(f, 'targetText'),
          targetLanguageCode: _reqLanguage(f, 'targetLanguageCode'),
          sourceRecordId: src);
    case EntityTypes.pronunciation:
      return Pronunciation(
          id: id,
          lexemeId: _reqRef(r, 'lexemeKey'),
          ipa: _reqString(f, 'ipa'),
          region: _optString(f, 'region'),
          audioAssetReference: _optString(f, 'audioAssetReference'),
          sourceRecordId: src);
    case EntityTypes.exampleSentence:
      return ExampleSentence(
          id: id,
          wordSenseId: _optRef(r, 'wordSenseKey'),
          lexemeId: _optRef(r, 'lexemeKey'),
          text: _reqString(f, 'text'),
          languageCode: _optLanguage(f, 'languageCode', lang),
          sourceRecordId: src);
    case EntityTypes.corpusSentence:
      final text = _reqString(f, 'text');
      if (text.trim().isEmpty) {
        throw ArgumentError.value(text, 'text', 'must not be empty');
      }
      final order = f['corpusOrder'];
      if (order is! int || order < 0) {
        throw ArgumentError.value(
            order, 'corpusOrder', 'is required and must be a non-negative integer');
      }
      return CorpusSentence(
          id: id,
          text: text,
          languageCode: _optLanguage(f, 'languageCode', lang),
          corpusOrder: order,
          sourceRecordId: src);
    case EntityTypes.sentenceTranslation:
      final from = _reqRef(r, 'fromSentenceKey');
      final to = _reqRef(r, 'toSentenceKey');
      if (from == to) {
        throw ArgumentError.value(f['toSentenceKey'], 'toSentenceKey',
            'must differ from fromSentenceKey');
      }
      return SentenceTranslation(fromId: from, toId: to);
    case EntityTypes.wordRelation:
      final typeName = _reqString(f, 'relationType');
      final type = WordRelationType.values.asNameMap()[typeName];
      if (type == null) {
        throw ArgumentError.value(typeName, 'relationType', 'is not a known relation type');
      }
      return WordRelation(
          id: id,
          fromLexemeId: _reqRef(r, 'fromLexemeKey'),
          toLexemeId: _reqRef(r, 'toLexemeKey'),
          type: type,
          sourceRecordId: src);
    default:
      throw ArgumentError.value(r.entityType, 'entityType', 'is not a known entity type');
  }
}
