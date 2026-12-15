import 'errors.dart';
import 'language_code.dart';
import 'result.dart';
import 'stable_id.dart';

void _requireNonEmpty(String value, String name) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, name, 'must not be empty');
  }
}

/// Optional media attached to a Lexeme or WordSense (Requirement 15.4, 15.5).
final class MediaAsset {
  MediaAsset({
    required this.id,
    required this.mediaType,
    required this.licenseId,
    required this.attributionText,
    required this.sourceReference,
  }) {
    _requireNonEmpty(mediaType, 'mediaType');
    _requireNonEmpty(licenseId, 'licenseId');
    _requireNonEmpty(sourceReference, 'sourceReference');
  }

  final StableId id;
  final String mediaType;
  final String licenseId;
  final String attributionText;
  final String sourceReference;
}

/// A language identified by its [LanguageCode] (Requirement 1.3).
final class Language {
  Language({required this.code, required this.name}) {
    _requireNonEmpty(name, 'name');
  }

  final LanguageCode code;
  final String name;
}

/// A dictionary headword (Requirement 1.6). Owns zero or more WordSenses
/// (Requirement 1.2), which reference it by [id]. [media] is optional
/// (Requirement 15.5).
final class Lexeme {
  Lexeme({
    required this.id,
    required this.lemma,
    required this.languageCode,
    required this.partOfSpeech,
    required this.sourceRecordId,
    List<MediaAsset> media = const [],
  }) : media = List.unmodifiable(media) {
    _requireNonEmpty(lemma, 'lemma');
  }

  final StableId id;
  final String lemma;
  final LanguageCode languageCode;
  final String partOfSpeech;
  final StableId sourceRecordId;
  final List<MediaAsset> media;
}

/// Kinds of LexemeForm (Requirement 1.10).
enum LexemeFormKind {
  lemma,
  plural,
  inflection,
  comparative,
  superlative,
  alternativeSpelling,
  regionalVariant,

  /// The Traditional Chinese spelling of a Lexeme whose lemma is
  /// Simplified (chinese-language D1).
  traditional,

  /// A romanization of the lemma, e.g. pinyin with tone marks
  /// (chinese-language D3).
  romanization,
}

/// A surface form of a [Lexeme].
final class LexemeForm {
  LexemeForm({
    required this.id,
    required this.lexemeId,
    required this.formText,
    required this.kind,
    required this.sourceRecordId,
  }) {
    _requireNonEmpty(formText, 'formText');
  }

  final StableId id;
  final StableId lexemeId;
  final String formText;
  final LexemeFormKind kind;
  final StableId sourceRecordId;
}

/// One meaning of a [Lexeme] (Requirement 1.7). [media] is optional
/// (Requirement 15.5).
final class WordSense {
  WordSense({
    required this.id,
    required this.lexemeId,
    required this.definitionText,
    required this.definitionLanguageCode,
    required this.senseOrder,
    required this.sourceRecordId,
    List<MediaAsset> media = const [],
  }) : media = List.unmodifiable(media) {
    _requireNonEmpty(definitionText, 'definitionText');
    if (senseOrder < 0) {
      throw ArgumentError.value(senseOrder, 'senseOrder', 'must be >= 0');
    }
  }

  final StableId id;
  final StableId lexemeId;
  final String definitionText;
  final LanguageCode definitionLanguageCode;

  /// Order within the owning Lexeme.
  final int senseOrder;
  final StableId sourceRecordId;
  final List<MediaAsset> media;
}

/// A translation linked to exactly one of a WordSense or a Lexeme
/// (Requirement 1.4, 1.5).
///
/// Invariant: exactly one of [wordSenseId] / [lexemeId] is non-null, and
/// [senseUnknown] is true iff the link is to the Lexeme.
final class Translation {
  /// Translation whose source identifies the WordSense (`senseUnknown` false).
  Translation.forSense({
    required this.id,
    required StableId this.wordSenseId,
    required this.targetText,
    required this.targetLanguageCode,
    required this.sourceRecordId,
  })  : lexemeId = null,
        senseUnknown = false {
    _requireNonEmpty(targetText, 'targetText');
  }

  /// Translation whose source does not identify the sense (`senseUnknown` true).
  Translation.forLexeme({
    required this.id,
    required StableId this.lexemeId,
    required this.targetText,
    required this.targetLanguageCode,
    required this.sourceRecordId,
  })  : wordSenseId = null,
        senseUnknown = true {
    _requireNonEmpty(targetText, 'targetText');
  }

  /// Builds from possibly-both/neither links, as read from storage. Throws
  /// [ArgumentError] unless exactly one link is given or if [senseUnknown]
  /// disagrees with the link.
  factory Translation({
    required StableId id,
    StableId? wordSenseId,
    StableId? lexemeId,
    required bool senseUnknown,
    required String targetText,
    required LanguageCode targetLanguageCode,
    required StableId sourceRecordId,
  }) {
    if ((wordSenseId == null) == (lexemeId == null)) {
      throw ArgumentError(
          'Translation must link to exactly one of wordSenseId or lexemeId.');
    }
    if (senseUnknown != (lexemeId != null)) {
      throw ArgumentError.value(senseUnknown, 'senseUnknown',
          'must be true exactly when the translation links to a lexeme.');
    }
    return wordSenseId != null
        ? Translation.forSense(
            id: id,
            wordSenseId: wordSenseId,
            targetText: targetText,
            targetLanguageCode: targetLanguageCode,
            sourceRecordId: sourceRecordId)
        : Translation.forLexeme(
            id: id,
            lexemeId: lexemeId!,
            targetText: targetText,
            targetLanguageCode: targetLanguageCode,
            sourceRecordId: sourceRecordId);
  }

  /// Like the default constructor but returns a [ValidationError] instead of
  /// throwing.
  static Result<Translation, ValidationError> create({
    required StableId id,
    StableId? wordSenseId,
    StableId? lexemeId,
    required bool senseUnknown,
    required String targetText,
    required LanguageCode targetLanguageCode,
    required StableId sourceRecordId,
  }) {
    try {
      return Success(Translation(
          id: id,
          wordSenseId: wordSenseId,
          lexemeId: lexemeId,
          senseUnknown: senseUnknown,
          targetText: targetText,
          targetLanguageCode: targetLanguageCode,
          sourceRecordId: sourceRecordId));
    } on ArgumentError catch (e) {
      return Failure(ValidationError(e.message.toString(),
          field: e.name ?? 'translation'));
    }
  }

  final StableId id;
  final StableId? wordSenseId;
  final StableId? lexemeId;
  final bool senseUnknown;
  final String targetText;
  final LanguageCode targetLanguageCode;
  final StableId sourceRecordId;
}

/// Pronunciation of a Lexeme or a LexemeForm (Requirement 1.8).
final class Pronunciation {
  Pronunciation({
    required this.id,
    this.lexemeId,
    this.lexemeFormId,
    required this.ipa,
    this.region,
    this.audioAssetReference,
    required this.sourceRecordId,
  }) {
    _requireNonEmpty(ipa, 'ipa');
    if (lexemeId == null && lexemeFormId == null) {
      throw ArgumentError(
          'Pronunciation must reference a lexemeId or a lexemeFormId.');
    }
  }

  final StableId id;
  final StableId? lexemeId;
  final StableId? lexemeFormId;
  final String ipa;
  final String? region;
  final String? audioAssetReference;
  final StableId sourceRecordId;
}

/// Example sentence illustrating a WordSense or Lexeme.
final class ExampleSentence {
  ExampleSentence({
    required this.id,
    this.wordSenseId,
    this.lexemeId,
    required this.text,
    required this.languageCode,
    required this.sourceRecordId,
  }) {
    _requireNonEmpty(text, 'text');
    if (wordSenseId == null && lexemeId == null) {
      throw ArgumentError(
          'ExampleSentence must reference a wordSenseId or a lexemeId.');
    }
  }

  final StableId id;
  final StableId? wordSenseId;
  final StableId? lexemeId;
  final String text;
  final LanguageCode languageCode;
  final StableId sourceRecordId;
}

/// Types of WordRelation (Requirement 1.9).
enum WordRelationType {
  synonym,
  antonym,
  related,
  derivation,
  wordFamily,
  hypernym,
  hyponym,
}

/// Directed relation between two Lexemes.
final class WordRelation {
  WordRelation({
    required this.id,
    required this.fromLexemeId,
    required this.toLexemeId,
    required this.type,
    required this.sourceRecordId,
  });

  final StableId id;
  final StableId fromLexemeId;
  final StableId toLexemeId;
  final WordRelationType type;
  final StableId sourceRecordId;
}
