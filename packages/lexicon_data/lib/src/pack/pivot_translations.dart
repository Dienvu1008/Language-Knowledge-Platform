import 'package:lexicon_core/lexicon_core.dart';

/// Whether an English sense of part of speech [pivotPos] may carry indirect
/// translations of [lexeme]. Chinese Words join the noun and proper-noun
/// entries of their sources (chinese-language D2), so for Chinese "noun"
/// and "name" count as one (中国 → "China"). A lexeme without a part of
/// speech (CC-CEDICT's 'unknown') takes any.
bool _samePartOfSpeech(Lexeme lexeme, String pivotPos) {
  final pos = lexeme.partOfSpeech;
  if (pos == 'unknown' || pos == pivotPos) return true;
  const nominal = {'noun', 'name'};
  return lexeme.languageCode.language == 'zh' &&
      nominal.contains(pos) &&
      nominal.contains(pivotPos);
}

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
    this.stopWords = const {},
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

  /// Function words of the pivot language, left out when pivot senses are
  /// ordered by the words they share with the lexeme's own definitions.
  final Set<String> stopWords;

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
      final via = await _pivotSenses(lexeme, [
        for (final s in senses)
          if ((senseId == null || s.id == senseId) &&
              s.definitionLanguageCode == pivot)
            s.definitionText,
      ]);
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
  Future<List<(WordSense, Translation)>> _pivotSenses(
      Lexeme lexeme, List<String> context_) async {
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
      // not get the translations of the noun "house". A lexeme whose
      // source gives none (CC-CEDICT's 'unknown') takes any.
      if (!_samePartOfSpeech(lexeme, owner.partOfSpeech)) continue;
      same.add((sense, t));
    }
    // Closest meaning first: pivot senses sharing more content words with
    // the lexeme's own definitions in the pivot language ("to call by
    // telephone" for "anrufen" before "to call out"); ties keep
    // translation id order.
    final context = _words(context_);
    if (context.isEmpty) return same;
    final scored = [
      for (final (i, p) in same.indexed)
        (p, _words([p.$1.definitionText]).intersection(context).length, i),
    ]..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$3.compareTo(b.$3));
    return [for (final s in scored) s.$1];
  }

  static final RegExp _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);

  Set<String> _words(Iterable<String> texts) => {
        for (final t in texts)
          for (final m in _word.allMatches(t.toLowerCase()))
            if (!stopWords.contains(m.group(0))) m.group(0)!,
      };
}
