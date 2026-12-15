import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show UserDictionaryStore;

import 'capability.dart';

/// The private user dictionary (user-dictionary Requirements 1, 2, 4.5):
/// entries, senses, translations and examples the user writes. They are
/// stored only in the User_Database and read, searched and looked up
/// together with the installed packs. Every method returns a [Result]; with
/// no User_Database each returns [CapabilityUnavailableError]
/// ([SdkCapability.userDictionary]).
///
/// A sense can be added to a User_Entry or to a dataset Lexeme of an
/// installed pack, a translation to a User_Sense or to a dataset WordSense,
/// an example to a User_Sense. Dataset records are never changed.
final class SdkUserDictionary {
  SdkUserDictionary(this._store, this._logger,
      {Future<void> Function(LanguageCode language)? onMultiwordChange})
      : _onMultiwordChange = onMultiwordChange;

  final UserDictionaryStore? _store;
  final LkpLogger _logger;
  final Future<void> Function(LanguageCode language)? _onMultiwordChange;

  static const _cap = SdkCapability.userDictionary;

  Future<Result<T, LkpError>> _r<T>(
      Future<Result<T, LkpError>> Function(UserDictionaryStore s) op) {
    final s = _store;
    if (s == null) return Future.value(unavailable<T>(_cap));
    return guardResult<T>(_logger, _cap, () => op(s));
  }

  /// Lets tap-to-look-up see a multiword headword at once (D7), a German
  /// single-word entry as a compound part (german-language D4) and a
  /// Chinese entry as a Word of the segmenter (chinese-language D5).
  Future<void> _multiword(LanguageCode language, Iterable<String> lemmas) async {
    final hook = _onMultiwordChange;
    if (hook != null &&
        (language.language == 'de' ||
            language.language == 'zh' ||
            lemmas.any((l) => l.contains(' ')))) {
      await hook(language);
    }
  }

  /// Creates a User_Entry. [languageCode] is a BCP 47 tag.
  Future<Result<Lexeme, LkpError>> createEntry({
    required String lemma,
    required String languageCode,
    required String partOfSpeech,
  }) =>
      _r((s) async {
        final r = await s.createEntry(
            lemma: lemma, languageCode: languageCode, partOfSpeech: partOfSpeech);
        if (r.valueOrNull case final e?) {
          await _multiword(e.languageCode, [e.lemma]);
        }
        return r;
      });

  /// Changes the lemma or part of speech of a User_Entry.
  Future<Result<Lexeme, LkpError>> updateEntry(StableId id,
          {String? lemma, String? partOfSpeech}) =>
      _r((s) async {
        final before = await s.lexemes.getById(id);
        final r = await s.updateEntry(id,
            lemma: lemma, partOfSpeech: partOfSpeech);
        if (r.valueOrNull case final e?) {
          await _multiword(
              e.languageCode, [e.lemma, if (before != null) before.lemma]);
        }
        return r;
      });

  /// Deletes a User_Entry with its senses, translations and examples. Saved
  /// items of its senses are kept and marked orphaned.
  Future<Result<void, LkpError>> deleteEntry(StableId id) => _r((s) async {
        final before = await s.lexemes.getById(id);
        final r = await s.deleteEntry(id);
        if (r.isSuccess && before != null) {
          await _multiword(before.languageCode, [before.lemma]);
        }
        return r;
      });

  /// User_Entries, optionally of one language, by lemma.
  Future<Result<List<Lexeme>, LkpError>> listEntries(
          {LanguageCode? languageCode}) =>
      _r((s) async => Success<List<Lexeme>, LkpError>(
          await s.listEntries(languageCode: languageCode)));

  /// Adds a User_Sense to a User_Entry or to a dataset Lexeme.
  Future<Result<WordSense, LkpError>> addSense(StableId lexemeId,
          {required String definition,
          required String definitionLanguageCode}) =>
      _r((s) => s.addSense(lexemeId,
          definition: definition,
          definitionLanguageCode: definitionLanguageCode));

  Future<Result<WordSense, LkpError>> updateSense(StableId id,
          {String? definition, String? definitionLanguageCode}) =>
      _r((s) => s.updateSense(id,
          definition: definition,
          definitionLanguageCode: definitionLanguageCode));

  /// Moves a User_Sense to [index] among the User_Senses of its lexeme.
  Future<Result<WordSense, LkpError>> moveSense(StableId id, int index) =>
      _r((s) => s.moveSense(id, index));

  /// Deletes a User_Sense with its translations and examples. Saved items
  /// of it are kept and marked orphaned.
  Future<Result<void, LkpError>> deleteSense(StableId id) =>
      _r((s) => s.deleteSense(id));

  /// Adds a User_Translation to a User_Sense or to a dataset WordSense.
  Future<Result<Translation, LkpError>> addTranslation(StableId wordSenseId,
          {required String text, required String targetLanguageCode}) =>
      _r((s) => s.addTranslation(wordSenseId,
          text: text, targetLanguageCode: targetLanguageCode));

  Future<Result<Translation, LkpError>> updateTranslation(StableId id,
          {String? text, String? targetLanguageCode}) =>
      _r((s) => s.updateTranslation(id,
          text: text, targetLanguageCode: targetLanguageCode));

  Future<Result<void, LkpError>> deleteTranslation(StableId id) =>
      _r((s) => s.deleteTranslation(id));

  /// Adds a User_Example to a User_Sense.
  Future<Result<ExampleSentence, LkpError>> addExample(StableId wordSenseId,
          {required String text, required String languageCode}) =>
      _r((s) =>
          s.addExample(wordSenseId, text: text, languageCode: languageCode));

  Future<Result<ExampleSentence, LkpError>> updateExample(StableId id,
          {String? text, String? languageCode}) =>
      _r((s) => s.updateExample(id, text: text, languageCode: languageCode));

  Future<Result<void, LkpError>> deleteExample(StableId id) =>
      _r((s) => s.deleteExample(id));

  /// The dataset headword a User_Sense was attached to, kept for display
  /// when its pack is not installed (D9). Null for senses of User_Entries.
  Future<Result<({String headword, LanguageCode language})?, LkpError>>
      hostOf(StableId senseId) => _r((s) async =>
          Success<({String headword, LanguageCode language})?, LkpError>(
              await s.hostSnapshotOf(senseId)));
}
