import 'package:lexicon_core/lexicon_core.dart';

import 'user_dictionary_store.dart';

/// The `lexicon_core` repositories over the installed packs with the
/// private user dictionary in front (user-dictionary Requirement 3, D3).
///
/// - An identifier with the `u-` prefix is read from the user dictionary
///   only, any other from the packs only.
/// - Lemma lookups return User_Entries first, then pack lexemes.
/// - Senses of a dataset Lexeme are its pack senses, then its User_Senses,
///   with `senseOrder` continuing after the pack senses. Translations of a
///   dataset WordSense are its pack translations, then its
///   User_Translations.
/// - A User_Sense whose Host_Lexeme is not installed stays readable by its
///   id but is left out of the host's sense list (D9).
/// - Without User_Content every read returns what the packs return.
final class LayeredRepositories {
  LayeredRepositories({
    required UserDictionaryStore user,
    required LexemeRepository lexemes,
    required WordSenseRepository wordSenses,
    required TranslationRepository translations,
    required PronunciationRepository pronunciations,
    required ExampleRepository examples,
    required WordRelationRepository wordRelations,
  })  : lexemes = _Lexemes(user, lexemes),
        wordSenses = _Senses(user, lexemes, wordSenses),
        translations = _Translations(user, translations),
        pronunciations = _Pronunciations(pronunciations),
        examples = _Examples(user, examples),
        wordRelations = _Relations(wordRelations);

  final LexemeRepository lexemes;
  final WordSenseRepository wordSenses;
  final TranslationRepository translations;
  final PronunciationRepository pronunciations;
  final ExampleRepository examples;
  final WordRelationRepository wordRelations;
}

bool _user(StableId id) => UserContentIds.isUserContent(id);

final class _Lexemes implements LexemeRepository {
  _Lexemes(this._u, this._p);
  final UserDictionaryStore _u;
  final LexemeRepository _p;

  @override
  Future<Lexeme?> getById(StableId id) =>
      _user(id) ? _u.lexemes.getById(id) : _p.getById(id);

  @override
  Future<List<Lexeme>> findByLemma(String lemma,
      {LanguageCode? languageCode}) async {
    final mine = await _u.lexemes.findByLemma(lemma, languageCode: languageCode);
    final packs = await _p.findByLemma(lemma, languageCode: languageCode);
    return mine.isEmpty ? packs : [...mine, ...packs];
  }

  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async =>
      _user(lexemeId) ? const [] : await _p.getForms(lexemeId);

  @override
  Future<List<Lexeme>> findByForm(String formText,
          {LanguageCode? languageCode}) =>
      _p.findByForm(formText, languageCode: languageCode);

  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) =>
      _user(sourceRecordId)
          ? _u.sourceRecord(sourceRecordId)
          : _p.getSourceRecord(sourceRecordId);
}

final class _Senses implements WordSenseRepository {
  _Senses(this._u, this._lexemes, this._p);
  final UserDictionaryStore _u;
  final LexemeRepository _lexemes;
  final WordSenseRepository _p;

  @override
  Future<WordSense?> getById(StableId id) =>
      _user(id) ? _u.senses.getById(id) : _p.getById(id);

  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async {
    if (_user(lexemeId)) return _u.senses.getByLexeme(lexemeId);
    final packs = await _p.getByLexeme(lexemeId);
    final mine = await _u.senses.getByLexeme(lexemeId);
    if (mine.isEmpty) return packs;
    // A host that is not installed shows no senses (D9).
    if (packs.isEmpty && await _lexemes.getById(lexemeId) == null) {
      return const [];
    }
    return [
      ...packs,
      for (final (i, s) in mine.indexed)
        WordSense(
          id: s.id,
          lexemeId: s.lexemeId,
          definitionText: s.definitionText,
          definitionLanguageCode: s.definitionLanguageCode,
          senseOrder: packs.length + i,
          sourceRecordId: s.sourceRecordId,
          media: s.media,
        ),
    ];
  }
}

final class _Translations implements TranslationRepository {
  _Translations(this._u, this._p);
  final UserDictionaryStore _u;
  final TranslationRepository _p;

  @override
  Future<List<Translation>> getByWordSense(StableId wordSenseId) async {
    if (_user(wordSenseId)) return _u.translations.getByWordSense(wordSenseId);
    final packs = await _p.getByWordSense(wordSenseId);
    final mine = await _u.translations.getByWordSense(wordSenseId);
    return mine.isEmpty ? packs : [...packs, ...mine];
  }

  @override
  Future<List<Translation>> getByLexeme(StableId lexemeId) async =>
      _user(lexemeId) ? const [] : await _p.getByLexeme(lexemeId);
}

final class _Pronunciations implements PronunciationRepository {
  _Pronunciations(this._p);
  final PronunciationRepository _p;

  @override
  Future<List<Pronunciation>> getByLexeme(StableId lexemeId) async =>
      _user(lexemeId) ? const [] : await _p.getByLexeme(lexemeId);

  @override
  Future<List<Pronunciation>> getByLexemeForm(StableId lexemeFormId) async =>
      _user(lexemeFormId) ? const [] : await _p.getByLexemeForm(lexemeFormId);
}

final class _Examples implements ExampleRepository {
  _Examples(this._u, this._p);
  final UserDictionaryStore _u;
  final ExampleRepository _p;

  @override
  Future<List<ExampleSentence>> getByWordSense(StableId wordSenseId) =>
      _user(wordSenseId)
          ? _u.examples.getByWordSense(wordSenseId)
          : _p.getByWordSense(wordSenseId);

  @override
  Future<List<ExampleSentence>> getByLexeme(StableId lexemeId) async =>
      _user(lexemeId) ? const [] : await _p.getByLexeme(lexemeId);

  @override
  Future<List<ExampleSentence>> getTranslations(StableId exampleId) async =>
      _user(exampleId) ? const [] : await _p.getTranslations(exampleId);
}

final class _Relations implements WordRelationRepository {
  _Relations(this._p);
  final WordRelationRepository _p;

  @override
  Future<List<WordRelation>> getFromLexeme(StableId lexemeId,
          {WordRelationType? type}) async =>
      _user(lexemeId) ? const [] : await _p.getFromLexeme(lexemeId, type: type);
}
