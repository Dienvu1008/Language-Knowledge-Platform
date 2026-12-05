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
  /// [targetLanguages]: translation language codes to keep (default `{'vi'}`,
  /// the English-Vietnamese MVP). Pass `null` to keep every valid language.
  KaikkiAdapter({this.targetLanguages = const {'vi'}});

  final Set<String>? targetLanguages;

  @override
  String get sourceName => kaikkiSourceName;

  @override
  Stream<RawRecord> read(SourceConfig config) async* {
    final path = config.inputPath;
    if (path == null) {
      throw ArgumentError.notNull('SourceConfig.inputPath');
    }
    final seenLexemeKeys = <String>{};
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
    final lang = _lang(langRaw);
    if (lang == null) return const [];

    final etym = entry['etymology_number'];
    var lexemeKey = '$langRaw/$word/$pos${etym is int ? '/$etym' : ''}';
    if (seenLexemeKeys != null) {
      var candidate = lexemeKey;
      for (var n = 2; !seenLexemeKeys.add(candidate); n++) {
        candidate = '$lexemeKey~$n';
      }
      lexemeKey = candidate;
    }

    final out = <RawRecord>[
      RawRecord(
        entityType: EntityTypes.lexeme,
        sourceRecordKey: lexemeKey,
        languageCode: lang,
        fields: {'lemma': word, 'partOfSpeech': pos},
      ),
    ];

    // Pronunciations: one per distinct IPA string.
    final seenIpa = <String>{};
    for (final s in _list(entry['sounds'])) {
      final ipa = _str(s['ipa']);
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
    var tIndex = 0;
    final glossToSenseKey = <String, String>{};
    for (final s in _list(entry['senses'])) {
      final glosses = [
        for (final g in (s['glosses'] is List ? s['glosses'] as List : const []))
          if (g is String && g.trim().isNotEmpty) g,
      ];
      if (glosses.isEmpty) continue;
      final senseKey = '$lexemeKey#s$order';
      final gloss = glosses.join('; ');
      for (final g in [gloss, ...glosses]) {
        glossToSenseKey.putIfAbsent(g.toLowerCase(), () => senseKey);
      }
      out.add(RawRecord(
        entityType: EntityTypes.wordSense,
        sourceRecordKey: senseKey,
        languageCode: lang,
        fields: {
          'lexemeKey': lexemeKey,
          'definitionText': gloss,
          'definitionLanguageCode': 'en',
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
        final r = _translation(t, lexemeKey, senseKey, lang, tIndex);
        if (r != null) {
          out.add(r);
          tIndex++;
        }
      }
      order++;
    }

    // Entry-level translations: attach to a sense when the translation's
    // sense label equals a gloss; otherwise record them with unknown sense.
    for (final t in _list(entry['translations'])) {
      final label = _str(t['sense'])?.toLowerCase();
      final r = _translation(
          t, lexemeKey, label == null ? null : glossToSenseKey[label], lang, tIndex);
      if (r != null) {
        out.add(r);
        tIndex++;
      }
    }
    return out;
  }

  RawRecord? _translation(Map<String, Object?> t, String lexemeKey,
      String? senseKey, LanguageCode lang, int index) {
    final target = _str(t['word']);
    final code = _str(t['lang_code']);
    if (target == null || code == null || _lang(code) == null) return null;
    final allowed = targetLanguages;
    if (allowed != null && !allowed.contains(code)) return null;
    return RawRecord(
      entityType: EntityTypes.translation,
      sourceRecordKey: '$lexemeKey#t$index',
      languageCode: lang,
      fields: {
        // The model requires exactly one of the two links.
        if (senseKey != null) 'wordSenseKey': senseKey else 'lexemeKey': lexemeKey,
        'targetText': target,
        'targetLanguageCode': code,
      },
    );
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

  static const _regionTags = {'US', 'UK', 'AU', 'CA', 'NZ', 'IE', 'GA', 'RP'};

  static String? _region(Object? tags) {
    if (tags is! List) return null;
    for (final t in tags) {
      if (t is String && _regionTags.contains(t)) return t;
    }
    return null;
  }
}
