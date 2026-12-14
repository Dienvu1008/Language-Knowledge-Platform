import 'package:lexicon_core/lexicon_core.dart';

/// Sense-level translations of [sourceLanguage] senses whose target text is
/// exactly [targetText] in [targetLanguage] (see
/// `KnowledgePackSet.translationsWithTarget`).
typedef TranslationsWithTarget = Future<List<Translation>> Function(
    String targetText, LanguageCode targetLanguage,
    {required LanguageCode sourceLanguage});

/// One translation shown for a Lexeme or sense (german-language D9).
///
/// A direct one is the record itself. An indirect one is a translation of
/// the English sense [viaSense], reached through [viaTranslation], the
/// English record that translates that sense into the lemma. Each of the
/// three records has its own source record for attribution (Requirement
/// 4.3).
final class TranslationEntry {
  const TranslationEntry.direct(this.translation)
      : isIndirect = false,
        viaSense = null,
        viaTranslation = null;

  const TranslationEntry.indirect(
    this.translation, {
    required WordSense this.viaSense,
    required Translation this.viaTranslation,
  }) : isIndirect = true;

  final Translation translation;
  final bool isIndirect;
  final WordSense? viaSense;
  final Translation? viaTranslation;

  LanguageCode get language => translation.targetLanguageCode;
}

/// Translations of a Lexeme by language, with indirect translations through
/// a pivot language (English) computed at read time (german-language D7,
/// D8). Nothing is stored.
///
/// For a Lexeme X with lemma L and a requested language T with no direct
/// translation of X into T: the pivot senses S that translate into L in X's
/// language and have X's part of speech, at most [maxSenses] of them
/// that have translations into T, give their translations into T.
/// Indirect translations belong to the Lexeme; for a sense they are given
/// only when the Lexeme has that one sense.
final class PivotTranslations {
  PivotTranslations({
    required TranslationsWithTarget withTarget,
    required LexemeRepository lexemes,
    required WordSenseRepository senses,
    required TranslationRepository translations,
    LanguageCode? pivot,
    this.maxSenses = 5,
  })  : _withTarget = withTarget,
        _lexemes = lexemes,
        _senses = senses,
        _translations = translations,
        pivot = pivot ?? LanguageCode('en');

  final TranslationsWithTarget _withTarget;
  final LexemeRepository _lexemes;
  final WordSenseRepository _senses;
  final TranslationRepository _translations;
  final LanguageCode pivot;
  final int maxSenses;

  /// Translations of [lexeme] (or of its sense [senseId]) grouped by
  /// language, in the order of [languages]; with no [languages], every
  /// language of the direct translations in tag order and no indirect ones.
  /// Within a language, direct translations come in repository order, then
  /// indirect ones by pivot sense.
  Future<List<TranslationEntry>> translationsOf(
    Lexeme lexeme, {
    StableId? senseId,
    List<LanguageCode>? languages,
    bool includeIndirect = true,
  }) async {
    final senses = await _senses.getByLexeme(lexeme.id);
    final direct = senseId != null
        ? await _translations.getByWordSense(senseId)
        : [
            ...await _translations.getByLexeme(lexeme.id),
            for (final s in senses) ...await _translations.getByWordSense(s.id),
          ];
    final byLanguage = <LanguageCode, List<TranslationEntry>>{};
    for (final t in direct) {
      (byLanguage[t.targetLanguageCode] ??= []).add(TranslationEntry.direct(t));
    }
    final order = languages ??
        (byLanguage.keys.toList()..sort((a, b) => a.tag.compareTo(b.tag)));

    final attaches = senseId == null ||
        (senses.length == 1 && senses.single.id == senseId);
    final missing = [
      if (includeIndirect && languages != null && attaches &&
          lexeme.languageCode != pivot)
        for (final l in {...languages})
          if (l != pivot && l != lexeme.languageCode && byLanguage[l] == null) l,
    ];
    if (missing.isNotEmpty) {
      final via = await _pivotSenses(lexeme);
      for (final l in missing) {
        final out = <TranslationEntry>[];
        final seen = <String>{};
        var used = 0;
        for (final (sense, link) in via) {
          if (used == maxSenses) break;
          final ts = [
            for (final t in await _translations.getByWordSense(sense.id))
              if (t.targetLanguageCode == l) t,
          ];
          if (ts.isEmpty) continue;
          used++;
          for (final t in ts) {
            if (seen.add(t.targetText)) {
              out.add(TranslationEntry.indirect(t,
                  viaSense: sense, viaTranslation: link));
            }
          }
        }
        if (out.isNotEmpty) byLanguage[l] = out;
      }
    }
    return [
      for (final l in {...order}) ...?byLanguage[l],
    ];
  }

  /// Pivot senses of the same part of speech translating into the lemma of
  /// [lexeme], each with that translation, in translation id order.
  Future<List<(WordSense, Translation)>> _pivotSenses(Lexeme lexeme) async {
    final links = await _withTarget(lexeme.lemma, lexeme.languageCode,
        sourceLanguage: pivot);
    final same = <(WordSense, Translation)>[];
    final seen = <StableId>{};
    for (final t in links) {
      final id = t.wordSenseId;
      if (t.targetText != lexeme.lemma ||
          t.targetLanguageCode != lexeme.languageCode ||
          id == null ||
          !seen.add(id)) {
        continue;
      }
      final sense = await _senses.getById(id);
      if (sense == null) continue;
      final owner = await _lexemes.getById(sense.lexemeId);
      if (owner == null || owner.languageCode != pivot) continue;
      // Only through the same part of speech: the place name "Haus" must
      // not get the translations of the noun "house".
      if (owner.partOfSpeech != lexeme.partOfSpeech) continue;
      same.add((sense, t));
    }
    return same;
  }
}
