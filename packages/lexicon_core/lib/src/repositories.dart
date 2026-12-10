import 'entities.dart';
import 'language_code.dart';
import 'provenance.dart';
import 'stable_id.dart';

/// Repository interfaces. Interfaces only; implementations live in
/// `lexicon_data`. All are read-oriented because the Knowledge_Database is
/// read-only at runtime (Requirement 3.2).

abstract interface class LexemeRepository {
  Future<Lexeme?> getById(StableId id);
  Future<List<Lexeme>> findByLemma(String lemma, {LanguageCode? languageCode});
  Future<List<LexemeForm>> getForms(StableId lexemeId);

  /// Lexemes that have a form with exactly [formText].
  Future<List<Lexeme>> findByForm(String formText, {LanguageCode? languageCode});
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId);
}

abstract interface class WordSenseRepository {
  Future<WordSense?> getById(StableId id);

  /// Senses of [lexemeId], ordered by `senseOrder`.
  Future<List<WordSense>> getByLexeme(StableId lexemeId);
}

abstract interface class TranslationRepository {
  Future<List<Translation>> getByWordSense(StableId wordSenseId);

  /// Translations linked directly to the lexeme (sense unknown).
  Future<List<Translation>> getByLexeme(StableId lexemeId);
}

abstract interface class PronunciationRepository {
  Future<List<Pronunciation>> getByLexeme(StableId lexemeId);
  Future<List<Pronunciation>> getByLexemeForm(StableId lexemeFormId);
}

abstract interface class ExampleRepository {
  Future<List<ExampleSentence>> getByWordSense(StableId wordSenseId);

  /// Examples attached to [lexemeId], including corpus sentences linked to
  /// it (e.g. Tatoeba).
  Future<List<ExampleSentence>> getByLexeme(StableId lexemeId);

  /// Translations of the example [exampleId], each an example sentence in
  /// its own language with its own source record. Empty when none exist.
  Future<List<ExampleSentence>> getTranslations(StableId exampleId);
}

abstract interface class WordRelationRepository {
  Future<List<WordRelation>> getFromLexeme(StableId lexemeId,
      {WordRelationType? type});
}
