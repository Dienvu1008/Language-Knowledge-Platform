import 'dart:convert';
import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';

import '../license_gate.dart';
import '../model.dart';
import '../record_schema.dart';

/// Source name used in provenance, Stable_Identifiers and the manifest.
const String kaikkiSourceName = 'kaikki';

/// License and attribution of Kaikki/Wiktextract data (Requirement 4.11).
/// Kaikki republishes Wiktionary under CC BY-SA 4.0 and asks for credit to
/// both Wiktionary and the Wiktextract project.
const SourceLicenseEntry kaikkiLicenseEntry = SourceLicenseEntry(
  licenseId: 'CC-BY-SA-4.0',
  attributionText:
      'Wiktionary contributors, via Kaikki.org (Wiktextract by Tatu Ylonen). '
      'Licensed under CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/).',
);

/// Manifest holding only the Kaikki entry. Merge it into a larger manifest
/// with `SourceLicenseManifest({...kaikkiLicenseManifest.entries, ...})`.
const SourceLicenseManifest kaikkiLicenseManifest =
    SourceLicenseManifest({kaikkiSourceName: kaikkiLicenseEntry});

/// Import_Adapter for Kaikki/Wiktextract JSONL dumps (Requirement 4.12).
///
/// Each line is one Wiktextract entry. Per entry it yields one lexeme, its
/// senses, example sentences, IPA pronunciations and translations. Provenance
/// (license, attribution) is attached per record by the pipeline from
/// [kaikkiLicenseManifest] (Requirement 4.3).
///
/// Reads the file at [SourceConfig.inputPath]. Audio references are not
/// emitted: each Commons audio file has its own license, which must be
/// captured before import (Requirement 4.11).
class KaikkiAdapter implements ImportAdapter {
  /// [sourceName]: provenance source name. Give each Wiktionary edition its
  /// own name (e.g. `kaikki-viwiktionary`), because Stable_Identifiers are
  /// derived from source name and entry key.
  /// [targetLanguages]: translation language codes to keep (default `{'vi'}`,
  /// the English-Vietnamese MVP). Pass `null` to keep every valid language.
  /// [entryLanguages]: entry `lang_code`s to import; `null` imports all.
  /// [definitionLanguageCode]: language the glosses are written in (`en` for
  /// the English Wiktionary, `vi` for the Vietnamese one).
  /// [excludeHanLemmas]: drop entries whose headword contains Han characters
  /// (Hán/Nôm), translations whose target text does, and senses whose gloss
  /// does (Sino-Vietnamese reading pointers).
  KaikkiAdapter({
    this.sourceName = kaikkiSourceName,
    this.targetLanguages = const {'vi'},
    this.entryLanguages,
    this.definitionLanguageCode = 'en',
    this.excludeHanLemmas = true,
    this.splitTranslationLists = false,
    this.linkBySenseIndex = false,
    this.translationIndexLanguages,
  });

  /// Builds an adapter from the `options` object of a build config source:
  /// `sourceName`, `targetLanguages` (list or null), `entryLanguages` (list or
  /// null), `definitionLanguageCode`, `excludeHanLemmas`.
  factory KaikkiAdapter.fromOptions(Map<String, Object?> options) {
    Set<String>? codes(String name, Set<String>? fallback) {
      if (!options.containsKey(name)) return fallback;
      final v = options[name];
      if (v == null) return null;
      if (v is! List) {
        throw FormatException('options.$name must be a list or null');
      }
      return {for (final e in v) e as String};
    }

    return KaikkiAdapter(
      sourceName: options['sourceName'] as String? ?? kaikkiSourceName,
      targetLanguages: codes('targetLanguages', const {'vi'}),
      entryLanguages: codes('entryLanguages', null),
      definitionLanguageCode:
          options['definitionLanguageCode'] as String? ?? 'en',
      excludeHanLemmas: options['excludeHanLemmas'] as bool? ?? true,
      splitTranslationLists:
          options['splitTranslationLists'] as bool? ?? false,
      linkBySenseIndex: options['linkBySenseIndex'] as bool? ?? false,
      translationIndexLanguages: codes('translationIndexLanguages', null),
    );
  }

  @override
  final String sourceName;
  final Set<String>? targetLanguages;
  final Set<String>? entryLanguages;
  final String definitionLanguageCode;
  final bool excludeHanLemmas;

  /// The German Wiktionary writes several renderings into one translation
  /// (`"call , to call up , to phone"`). With this flag each becomes its own
  /// translation, and spaced brackets are closed up (`"call ( against )"` →
  /// `"call (against)"`). German-language D2.
  final bool splitTranslationLists;

  /// The German Wiktionary numbers its senses (`sense_index` "1", "2a") and
  /// points entry-level translations at them. With this flag such a
  /// translation is attached to the numbered sense instead of the lexeme.
  /// Off by default so the other editions keep their records unchanged.
  final bool linkBySenseIndex;

  /// Keeps translation Stable_Identifiers when target languages are added
  /// (german-language task 5). Translation keys are `<lexeme>#t<n>`, with
  /// `n` counting the entry's kept translations. With this set, only
  /// translations into these languages are counted that way, so their keys
  /// stay what they were before; any other language gets its own counter
  /// (`<lexeme>#tde0`, `#tde1`, ...). Null: one counter for all (the
  /// original scheme).
  final Set<String>? translationIndexLanguages;

  static final RegExp _han = RegExp(r'\p{Script=Han}', unicode: true);

  /// Languages written in Han characters, which [excludeHanLemmas] never
  /// filters (chinese-language): their headwords, glosses and translations
  /// into them are kept.
  static const hanLanguages = {'zh'};

  /// Language of the entry being mapped (set by [mapEntry]).
  String _entryLanguage = '';

  bool _isHan(String text) =>
      excludeHanLemmas &&
      !hanLanguages.contains(_entryLanguage) &&
      _han.hasMatch(text);

  bool _isHanTarget(String languageCode, String text) =>
      excludeHanLemmas &&
      !hanLanguages.contains(languageCode) &&
      _han.hasMatch(text);

  /// The Simplified spelling of a Mandarin translation: "詞典 /词典" →
  /// "词典"; a text without " /" is the same in both scripts.
  static String mandarinSimplified(String text) {
    final i = text.lastIndexOf(' /');
    return (i < 0 ? text : text.substring(i + 2)).trim();
  }

  /// Whether [gloss] is a redirect stub instead of a definition: a MediaWiki
  /// magic word such as `__NOTITLECONVERT__`, or zhwiktionary's "see the
  /// Traditional character" note.
  static bool isRedirectGloss(String gloss) =>
      _magicWord.hasMatch(gloss) || _seeCharacter.hasMatch(gloss);
  static final RegExp _magicWord = RegExp(r'__[A-Z]+__');
  static final RegExp _seeCharacter = RegExp(r'^\s*關於「[^」]+」的發音和釋義，請見「[^」]+」');

  /// The `forms` item tagged Simplified-Chinese, if any.
  static String? _simplifiedForm(Object? raw) {
    for (final f in _list(raw)) {
      final tags = f['tags'];
      if (tags is List && tags.contains('Simplified-Chinese')) {
        return _str(f['form']);
      }
    }
    return null;
  }

  /// Standard Mandarin pinyin of an entry ("xuéxí"), from its first sound
  /// tagged Mandarin and Pinyin, Standard first ("xíng (xing²)" → "xíng").
  static String? _mandarinPinyin(Object? raw) {
    String? any;
    for (final s in _list(raw)) {
      final p = _str(s['zh_pron']);
      final tags = s['tags'];
      if (p == null || tags is! List) continue;
      if (!tags.contains('Mandarin') || !tags.contains('Pinyin')) continue;
      final text = p.split(' (').first.trim();
      if (text.isEmpty) continue;
      if (tags.contains('Standard') || tags.contains('Standard-Chinese')) {
        return text;
      }
      // Without "Standard": only an untagged Mandarin reading, not a
      // dialect one (Chengdu, Xi'an, Dungan).
      if (any == null &&
          tags.every((t) => t == 'Mandarin' || t == 'Pinyin')) {
        any = text;
      }
    }
    return any;
  }

  /// Translations into Chinese: only Mandarin in Simplified characters
  /// (the tables also list Cantonese, Hokkien, Dungan and the Traditional
  /// spelling of each Mandarin word).
  static bool _isMandarinSimplified(Map<String, Object?> t,
      {bool mandarin = false}) {
    final lang = _str(t['lang']) ?? '';
    if (!mandarin && !lang.contains('Mandarin')) return false;
    final tags = t['tags'];
    return !(tags is List &&
        (tags.contains('Traditional-Chinese') || tags.contains('Dungan')));
  }

  /// Reads [SourceConfig.inputPath], or every file in `options.inputPaths`
  /// (a list) in order. Several files of one Wiktionary edition, e.g. its
  /// English and Vietnamese entries, can so form a single source.
  @override
  Stream<RawRecord> read(SourceConfig config) async* {
    final listed = config.options['inputPaths'];
    final paths = switch (listed) {
      final List<Object?> l => [for (final p in l) p! as String],
      null => [if (config.inputPath case final String p) p],
      _ => throw const FormatException('options.inputPaths must be a list'),
    };
    if (paths.isEmpty) {
      throw ArgumentError.notNull('SourceConfig.inputPath');
    }
    final seenLexemeKeys = <String>{};
    for (final path in paths) {
      yield* _readFile(path, seenLexemeKeys);
    }
  }

  Stream<RawRecord> _readFile(String path, Set<String> seenLexemeKeys) async* {
    var lineNo = 0;
    final lines =
        File(path).openRead().transform(utf8.decoder).transform(const LineSplitter());
    await for (final line in lines) {
      lineNo++;
      if (line.trim().isEmpty) continue;
      final Object? decoded;
      try {
        decoded = jsonDecode(line);
      } on FormatException catch (e) {
        throw FormatException('Invalid JSON at $path line $lineNo: ${e.message}');
      }
      if (decoded is! Map<String, Object?>) {
        throw FormatException('Expected a JSON object at $path line $lineNo');
      }
      for (final r in mapEntry(decoded, seenLexemeKeys: seenLexemeKeys)) {
        yield r;
      }
    }
  }

  /// Maps one Wiktextract [entry] to raw records. [seenLexemeKeys] makes
  /// lexeme keys unique and deterministic across a file (entries that repeat
  /// word, language, part of speech and etymology get a `~n` suffix).
  List<RawRecord> mapEntry(Map<String, Object?> entry,
      {Set<String>? seenLexemeKeys}) {
    final word = _str(entry['word']);
    final pos = _str(entry['pos']);
    final langRaw = _str(entry['lang_code']);
    if (word == null || pos == null || langRaw == null) return const [];
    final allowedEntries = entryLanguages;
    if (allowedEntries != null && !allowedEntries.contains(langRaw)) {
      return const [];
    }
    _entryLanguage = langRaw;
    if (_isHan(word)) return const [];
    final lang = _lang(langRaw);
    if (lang == null) return const [];
    // Chinese (chinese-language D1, D3): the Wiktionaries file a word under
    // its Traditional spelling and redirect from the Simplified one.
    final isChinese = langRaw == 'zh';
    if (isChinese && pos == 'soft-redirect') return const [];
    var lemma = word;
    String? traditional;
    String? pinyin;
    if (isChinese) {
      final simplified = _simplifiedForm(entry['forms']);
      if (simplified != null && simplified != word) {
        lemma = simplified;
        traditional = word;
      }
      pinyin = _mandarinPinyin(entry['sounds']);
    }

    final etym = entry['etymology_number'];
    var lexemeKey = '$langRaw/$word/$pos${etym is int ? '/$etym' : ''}';
    if (seenLexemeKeys != null) {
      var candidate = lexemeKey;
      for (var n = 2; !seenLexemeKeys.add(candidate); n++) {
        candidate = '$lexemeKey~$n';
      }
      lexemeKey = candidate;
    }

    // Pipeline-only lexeme fields (vocabulary-selection Requirement 4, D2):
    // the entry's inflection table, its form-of targets, its sense tags and
    // flags. They feed release_metadata.sqlite and lexeme_form only.
    final forms = [
      for (final f in _forms(entry['forms'], word, langRaw))
        if (f.first != lemma) f,
      if (traditional != null) [traditional, 'traditional'],
      if (pinyin != null) [pinyin, 'romanization'],
    ];
    final formOf = <String, List<String>>{};
    // Tags per sense, so that a rule can ask whether every sense has one.
    final tags = <List<String>>[];
    var senseCount = 0;
    var formOfSenses = 0;
    for (final s in _list(entry['senses'])) {
      final senseTags = {
        for (final t in (s['tags'] is List ? s['tags'] as List : const []))
          if (t is String) t,
      };
      tags.add(senseTags.toList()..sort());
      senseCount++;
      final isFormOf = senseTags.contains('form-of');
      final isAltOf = senseTags.contains('alt-of');
      if (!isFormOf && !isAltOf) continue;
      formOfSenses++;
      if (senseTags.any(skipFormOfTags.contains)) continue;
      final kind = isAltOf
          ? 'alternativeSpelling'
          : formKindFor(langRaw, senseTags);
      if (kind == null) continue;
      for (final key in [if (isFormOf) 'form_of', if (isAltOf) 'alt_of']) {
        for (final t in _list(s[key])) {
          final target = _str(t['word']);
          if (target != null && target != word && !_isHan(target)) {
            formOf.putIfAbsent('$target\u0000$kind', () => [target, kind]);
          }
        }
      }
    }
    // Recordings on Wikimedia Commons (pm-2-audio D4): file name and
    // region, in entry order; for Chinese only Mandarin ones. Kept in the
    // release metadata, not in the dictionary tables.
    final audio = <List<String>>[];
    final seenAudio = <String>{};
    for (final s in _list(entry['sounds'])) {
      final file = _str(s['audio']);
      if (file == null || !seenAudio.add(file)) continue;
      if (isChinese &&
          !(s['tags'] is List && (s['tags'] as List).contains('Mandarin'))) {
        continue;
      }
      audio.add([file, _audioRegion(s['tags'])]);
    }
    final out = <RawRecord>[
      RawRecord(
        entityType: EntityTypes.lexeme,
        sourceRecordKey: lexemeKey,
        languageCode: lang,
        fields: {
          'lemma': lemma,
          'partOfSpeech': pos,
          if (pinyin != null) 'pinyin': pinyin,
          if (audio.isNotEmpty) 'audio': audio,
          if (forms.isNotEmpty) 'forms': forms,
          if (formOf.isNotEmpty)
            'formOf': [
              for (final k in formOf.keys.toList()..sort()) formOf[k]!,
            ],
          if (senseCount > 0 && formOfSenses == senseCount) 'formOfOnly': true,
          if (pos == 'name') 'properNoun': true,
          // Always present, also with no tags, so that a merged lexeme knows
          // every sense of every contributor.
          if (senseCount > 0) 'senseTags': tags,
        },
      ),
    ];

    // Pronunciations: one per distinct IPA string.
    final seenIpa = <String>{};
    for (final s in _list(entry['sounds'])) {
      final ipa = _str(s['ipa']);
      // Chinese entries list IPA for many Chinese languages; keep Mandarin.
      if (isChinese &&
          !(s['tags'] is List && (s['tags'] as List).contains('Mandarin'))) {
        continue;
      }
      if (ipa == null || !seenIpa.add(ipa)) continue;
      final region = _region(s['tags']);
      out.add(RawRecord(
        entityType: EntityTypes.pronunciation,
        sourceRecordKey: '$lexemeKey#p${seenIpa.length - 1}',
        languageCode: lang,
        fields: {
          'lexemeKey': lexemeKey,
          'ipa': ipa,
          if (region != null) 'region': region,
        },
      ));
    }

    // Senses and their examples / translations.
    var order = 0;
    final keys = _TranslationKeys(lexemeKey, translationIndexLanguages);
    var hanSenses = 0;
    final glossToSenseKey = <String, String>{};
    // The German Wiktionary numbers senses ("1", "2a") and points entry-level
    // translations at them with `sense_index`.
    final indexToSenseKey = <String, String>{};
    for (final s in _list(entry['senses'])) {
      final glosses = [
        for (final g in (s['glosses'] is List ? s['glosses'] as List : const []))
          if (g is String && g.trim().isNotEmpty) g,
      ];
      if (glosses.isEmpty) continue;
      // zhwiktionary: a Simplified character's page only points to the
      // Traditional one ("__NOTITLECONVERT__ 關於「习」的發音和釋義，請見「習」。").
      if (glosses.any(isRedirectGloss)) continue;
      if (glosses.any(_isHan)) {
        hanSenses++;
        continue;
      }
      final senseKey = '$lexemeKey#s$order';
      final gloss = glosses.join('; ');
      for (final g in [gloss, ...glosses]) {
        glossToSenseKey.putIfAbsent(g.toLowerCase(), () => senseKey);
      }
      if (_index(s['sense_index']) case final i?) {
        indexToSenseKey.putIfAbsent(i, () => senseKey);
      }
      out.add(RawRecord(
        entityType: EntityTypes.wordSense,
        sourceRecordKey: senseKey,
        languageCode: lang,
        fields: {
          'lexemeKey': lexemeKey,
          'definitionText': gloss,
          'definitionLanguageCode': definitionLanguageCode,
          'senseOrder': order,
        },
      ));
      var e = 0;
      for (final ex in _list(s['examples'])) {
        final text = _str(ex['text']);
        if (text == null) continue;
        out.add(RawRecord(
          entityType: EntityTypes.exampleSentence,
          sourceRecordKey: '$senseKey#e$e',
          languageCode: lang,
          fields: {
            'wordSenseKey': senseKey,
            'lexemeKey': lexemeKey,
            'text': text,
            'languageCode': langRaw,
          },
        ));
        e++;
      }
      for (final t in _list(s['translations'])) {
        out.addAll(_translations(t, lexemeKey, senseKey, lang, keys));
      }
      order++;
    }

    // Every sense was a Hán/Nôm reading pointer: the entry has no content
    // left once those are filtered.
    if (order == 0 && hanSenses > 0) return const [];

    // Entry-level translations: attach to the sense their `sense_index`
    // names, else to a sense whose gloss equals their sense label; otherwise
    // record them with unknown sense.
    for (final t in _list(entry['translations'])) {
      final label = _str(t['sense'])?.toLowerCase();
      final senseKey = switch (
              linkBySenseIndex ? _index(t['sense_index']) : null) {
            final i? => indexToSenseKey[i],
            null => null,
          } ??
          (label == null ? null : glossToSenseKey[label]);
      out.addAll(_translations(t, lexemeKey, senseKey, lang, keys));
    }
    return out;
  }

  static final RegExp _listSeparator = RegExp(r'\s+,\s+');
  static final RegExp _openBracket = RegExp(r'\(\s+');
  static final RegExp _closeBracket = RegExp(r'\s+\)');

  /// Renderings of one translation item: one, or several with
  /// [splitTranslationLists].
  List<String> _renderings(String target) {
    if (!splitTranslationLists) return [target];
    return [
      for (final part in target.split(_listSeparator))
        if (part
                .replaceAll(_openBracket, '(')
                .replaceAll(_closeBracket, ')')
                .trim()
            case final p when p.isNotEmpty && p != ',')
          p,
    ];
  }

  List<RawRecord> _translations(Map<String, Object?> t, String lexemeKey,
      String? senseKey, LanguageCode lang, _TranslationKeys keys) {
    var target = _str(t['word']);
    var code = _str(t['lang_code']);
    // The English Wiktionary writes Mandarin mostly as "cmn" (about 25
    // times as often as "zh" in the 2026 dump).
    final cmn = code == 'cmn';
    if (cmn) code = 'zh';
    if (target == null || code == null || _lang(code) == null) return const [];
    if (_isHanTarget(code, target)) return const [];
    if (code == 'zh') {
      if (!_isMandarinSimplified(t, mandarin: cmn)) return const [];
      // "詞典 /词典": the Traditional spelling, then the Simplified one.
      target = mandarinSimplified(target);
      if (target.isEmpty) return const [];
    }
    final allowed = targetLanguages;
    if (allowed != null && !allowed.contains(code)) return const [];
    final seen = <String>{};
    return [
      for (final text in _renderings(target))
        if (seen.add(text))
          RawRecord(
            entityType: EntityTypes.translation,
            sourceRecordKey: keys.next(code),
            languageCode: lang,
            fields: {
              // The model requires exactly one of the two links.
              if (senseKey != null)
                'wordSenseKey': senseKey
              else
                'lexemeKey': lexemeKey,
              'targetText': text,
              'targetLanguageCode': code,
            },
          ),
    ];
  }

  /// A sense number as text ("1", "2a"), from a string or an integer.
  static String? _index(Object? v) => switch (v) {
        final String s when s.trim().isNotEmpty => s.trim(),
        final int i => '$i',
        _ => null,
      };

  /// Sense tags that keep a form-of sense from becoming a form: the target is
  /// then a different, usually rare, word (dialect past tenses such as
  /// "book" for "bake", abbreviations such as "API").
  static const skipFormOfTags = {
    'obsolete',
    'archaic',
    'dialectal',
    'nonstandard',
    'rare',
    'abbreviation',
    'acronym',
    'initialism',
    'clipping',
  };

  /// Tags of `forms` items that are not forms of the word.
  static const _skipFormTags = {
    'table-tags',
    'inflection-template',
    'romanization',
    'canonical',
    'class',
    'transliteration',
  };

  static String _formKind(Set<String> tags) {
    if (tags.contains('plural')) return 'plural';
    if (tags.contains('comparative')) return 'comparative';
    if (tags.contains('superlative')) return 'superlative';
    if (tags.contains('alternative') || tags.contains('misspelling')) {
      return 'alternativeSpelling';
    }
    return 'inflection';
  }

  /// Tags of `forms` items and form-of senses that name another word used
  /// with the entry, not a form of it: the classifiers of a Vietnamese noun
  /// ("cái", "căn", "ngôi" for "nhà"), 4,370 items in the English
  /// edition's Vietnamese entries (L11, ADR 0019).
  static const notAFormTags = {'classifier'};

  /// The `lexeme_form` kind of a form with [tags] of an entry in the
  /// language [lang], or null when it is no form of the entry
  /// (L11, ADR 0019):
  /// - a classifier ([notAFormTags]) is never a form;
  /// - a language without inflection (`uninflectedLanguages`, Vietnamese)
  ///   keeps only alternative spellings, case variants ("A" for "a")
  ///   included; its reduplications ("đo đỏ" for "đỏ") and other tagged
  ///   words are not forms. Its packs then hold no `inflection`, `plural`,
  ///   `comparative` or `superlative` form.
  /// Other languages get [_formKind] unchanged.
  static String? formKindFor(String lang, Set<String> tags) {
    if (tags.any(notAFormTags.contains)) return null;
    final kind = _formKind(tags);
    if (!uninflectedLanguages.contains(lang)) return kind;
    if (kind == 'alternativeSpelling' ||
        tags.contains('lowercase') ||
        tags.contains('uppercase')) {
      return 'alternativeSpelling';
    }
    return null;
  }

  /// An entry's inflection table as sorted `[form, kind]` pairs, without the
  /// lemma itself, template rows, romanizations and periphrastic forms
  /// ("more free").
  List<List<String>> _forms(Object? raw, String word, String lang) {
    final out = <String, String>{};
    final singleWord = !word.contains(' ');
    for (final f in _list(raw)) {
      final form = _str(f['form']);
      if (form == null || form == word || _isHan(form)) continue;
      if (singleWord && form.contains(' ')) continue;
      final tags = {
        for (final t in (f['tags'] is List ? f['tags'] as List : const []))
          if (t is String) t,
      };
      if (tags.any(_skipFormTags.contains)) continue;
      final kind = formKindFor(lang, tags);
      if (kind == null) continue;
      out.putIfAbsent(form, () => kind);
    }
    return [
      for (final k in out.keys.toList()..sort()) [k, out[k]!],
    ];
  }

  static String? _str(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;

  static Iterable<Map<String, Object?>> _list(Object? v) sync* {
    if (v is! List) return;
    for (final e in v) {
      if (e is Map<String, Object?>) yield e;
    }
  }

  static LanguageCode? _lang(String raw) => switch (LanguageCode.parse(raw)) {
        Success(:final value) => value,
        Failure() => null,
      };

  /// Wiktextract sound tags that name a pronunciation region, mapped to the
  /// stored region label. English varieties keep their codes; Vietnamese
  /// dialect tags become place names.
  static const _regionTags = {
    'US': 'US',
    'UK': 'UK',
    'AU': 'AU',
    'CA': 'CA',
    'NZ': 'NZ',
    'IE': 'IE',
    'GA': 'GA',
    'RP': 'RP',
    'Hà-Nội': 'Hà Nội',
    'Huế': 'Huế',
    'Saigon': 'Sài Gòn',
    'Vinh': 'Vinh',
    'Thanh-Chương': 'Thanh Chương',
    'Hà-Tĩnh': 'Hà Tĩnh',
  };

  static String? _region(Object? tags) {
    if (tags is! List) return null;
    for (final t in tags) {
      final region = _regionTags[t];
      if (region != null) return region;
    }
    return null;
  }

  /// More tags the recordings use (pm-2-audio); IPA regions are unchanged.
  static const _audioRegionTags = {
    'Received-Pronunciation': 'UK',
    'General-American': 'US',
    'Australia': 'AU',
    'Canada': 'CA',
    'New-Zealand': 'NZ',
    'Ireland': 'IE',
    'Hanoi': 'Hà Nội',
    'Ho-Chi-Minh-City': 'Sài Gòn',
    'Germany': 'DE',
    'Austria': 'AT',
    'Switzerland': 'CH',
    'Mainland-China': 'CN',
    'Taiwan': 'TW',
  };

  /// Region label of a recording's [tags], or '' when none is known.
  static String _audioRegion(Object? tags) {
    final region = _region(tags);
    if (region != null) return region;
    if (tags is! List) return '';
    for (final t in tags) {
      final r = _audioRegionTags[t];
      if (r != null) return r;
    }
    return '';
  }
}

/// Translation keys of one entry (see
/// [KaikkiAdapter.translationIndexLanguages]).
final class _TranslationKeys {
  _TranslationKeys(this.lexemeKey, this.shared);

  final String lexemeKey;
  final Set<String>? shared;
  var _next = 0;
  final _perLanguage = <String, int>{};

  String next(String languageCode) {
    final s = shared;
    if (s == null || s.contains(languageCode)) return '$lexemeKey#t${_next++}';
    final n = _perLanguage[languageCode] ?? 0;
    _perLanguage[languageCode] = n + 1;
    return '$lexemeKey#t$languageCode$n';
  }
}
