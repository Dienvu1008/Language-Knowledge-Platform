import 'dart:convert';
import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';

import '../license_gate.dart';
import '../model.dart';
import '../record_schema.dart';

/// Default provenance source name of Tatoeba records.
const String tatoebaSourceName = 'tatoeba';

/// Source-level license of Tatoeba sentences. It satisfies the license gate;
/// every sentence also carries its own license and attribution (PM-1
/// Requirement 2).
const SourceLicenseEntry tatoebaLicenseEntry = SourceLicenseEntry(
  licenseId: 'CC-BY-2.0-FR',
  attributionText:
      'Sentences from Tatoeba (https://tatoeba.org). Licensed under CC BY 2.0 '
      'FR (https://creativecommons.org/licenses/by/2.0/fr/); some sentences '
      'under CC0 1.0.',
);

/// Import_Adapter for Tatoeba weekly exports (PM-1).
///
/// Reads tab-separated files:
/// - [sentenceFiles]: `id, lang, text[, username, added, modified]`
///   (`*_sentences_detailed.tsv` or `*_sentences.tsv`).
/// - [linkFiles]: `id, translation id` (e.g. `eng-vie_links.tsv`).
/// - [cc0Files]: `id, lang, text, modified` (`*_sentences_CC0.tsv`); the
///   sentences listed there are licensed CC0 1.0.
///
/// Emits only sentences that form a pair with a sentence of another mapped
/// language, each once, in ascending Tatoeba id order, as
/// [EntityTypes.corpusSentence] records with their own license and
/// attribution. Then emits one [EntityTypes.sentenceTranslation] per
/// direction of each pair, sorted. The output does not depend on the line
/// order of the files.
class TatoebaAdapter implements ImportAdapter {
  TatoebaAdapter({
    this.sourceName = tatoebaSourceName,
    required this.sentenceFiles,
    required this.linkFiles,
    this.cc0Files = const [],
    this.languages = const {'eng': 'en', 'vie': 'vi'},
  });

  /// Builds an adapter from build-config options: `sourceName`, `sentences`,
  /// `links`, `cc0` (lists of paths) and `languages` (Tatoeba code to
  /// BCP 47 tag).
  factory TatoebaAdapter.fromOptions(Map<String, Object?> options) {
    List<String> paths(String name, {bool required = true}) {
      final v = options[name];
      if (v == null && !required) return const [];
      if (v is! List || v.isEmpty && required) {
        throw FormatException('options.$name must be a non-empty list of paths');
      }
      return [for (final e in v) e as String];
    }

    final langs = options['languages'];
    return TatoebaAdapter(
      sourceName: options['sourceName'] as String? ?? tatoebaSourceName,
      sentenceFiles: paths('sentences'),
      linkFiles: paths('links'),
      cc0Files: paths('cc0', required: false),
      languages: langs == null
          ? const {'eng': 'en', 'vie': 'vi'}
          : (langs as Map).map((k, v) => MapEntry(k as String, v as String)),
    );
  }

  @override
  final String sourceName;
  final List<String> sentenceFiles;
  final List<String> linkFiles;
  final List<String> cc0Files;

  /// Tatoeba (ISO 639-3) code to BCP 47 tag; other languages are ignored.
  final Map<String, String> languages;

  static const _url = 'https://tatoeba.org/sentences/show/';

  /// CC BY attribution for sentence [id] by [username] (PM-1 Requirement
  /// 2.5).
  static String ccByAttribution(int id, String? username) {
    final who = username == null || username.isEmpty || username == r'\N'
        ? 'Tatoeba contributors'
        : username;
    return 'Tatoeba sentence #$id by $who ($_url$id), CC BY 2.0 FR.';
  }

  /// CC0 attribution for sentence [id].
  static String cc0Attribution(int id) =>
      'Tatoeba sentence #$id ($_url$id), CC0 1.0.';

  @override
  Stream<RawRecord> read(SourceConfig config) async* {
    // 1. Pairs, normalized to (smaller id, larger id).
    final pairs = <(int, int)>{};
    for (final path in linkFiles) {
      await for (final (line, fields) in _rows(path)) {
        if (fields.length < 2) throw _bad(path, line, 'expected 2 fields');
        final a = _id(path, line, fields[0]);
        final b = _id(path, line, fields[1]);
        if (a == b) continue;
        pairs.add(a < b ? (a, b) : (b, a));
      }
    }
    final wanted = {for (final p in pairs) ...[p.$1, p.$2]};

    // 2. Sentences of mapped languages that occur in a pair.
    final sentences = <int, _Sentence>{};
    for (final path in sentenceFiles) {
      await for (final (line, fields) in _rows(path)) {
        if (fields.length < 3) throw _bad(path, line, 'expected at least 3 fields');
        final id = _id(path, line, fields[0]);
        if (!wanted.contains(id)) continue;
        final lang = languages[fields[1]];
        if (lang == null) continue;
        final text = fields[2].trim();
        if (text.isEmpty || text == r'\N') continue;
        final s = _Sentence(id, lang, text, fields.length > 3 ? fields[3] : null);
        final old = sentences[id];
        if (old != null && !old.sameAs(s)) {
          throw _bad(path, line, 'sentence $id differs from an earlier line');
        }
        sentences[id] = s;
      }
    }

    // 3. CC0 sentence ids.
    final cc0 = <int>{};
    for (final path in cc0Files) {
      await for (final (line, fields) in _rows(path)) {
        if (fields.isEmpty || fields[0].isEmpty) continue;
        cc0.add(_id(path, line, fields[0]));
      }
    }

    // 4. Keep pairs of two known sentences in different languages.
    final kept = <(int, int)>[
      for (final p in pairs)
        if (sentences[p.$1] case final a?)
          if (sentences[p.$2] case final b?)
            if (a.language != b.language) p,
    ];
    final emitted = {for (final p in kept) ...[p.$1, p.$2]}.toList()..sort();

    for (final id in emitted) {
      final s = sentences[id]!;
      final isCc0 = cc0.contains(id);
      yield RawRecord(
        entityType: EntityTypes.corpusSentence,
        sourceRecordKey: 's/$id',
        languageCode: LanguageCode(s.language),
        fields: {'text': s.text, 'languageCode': s.language, 'corpusOrder': id},
        licenseId: isCc0 ? 'CC0-1.0' : 'CC-BY-2.0-FR',
        attributionText:
            isCc0 ? cc0Attribution(id) : ccByAttribution(id, s.username),
      );
    }

    final directed = <(int, int)>[
      for (final p in kept) ...[p, (p.$2, p.$1)],
    ]..sort((x, y) => x.$1 != y.$1 ? x.$1.compareTo(y.$1) : x.$2.compareTo(y.$2));
    for (final (from, to) in directed) {
      yield RawRecord(
        entityType: EntityTypes.sentenceTranslation,
        sourceRecordKey: 't/$from/$to',
        fields: {'fromSentenceKey': 's/$from', 'toSentenceKey': 's/$to'},
      );
    }
  }

  static Stream<(int, List<String>)> _rows(String path) async* {
    var line = 0;
    await for (final text in File(path)
        .openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      line++;
      final t = line == 1 && text.startsWith('\uFEFF') ? text.substring(1) : text;
      if (t.isEmpty) continue;
      yield (line, t.split('\t'));
    }
  }

  static int _id(String path, int line, String raw) {
    final v = int.tryParse(raw.trim());
    if (v == null || v < 0) throw _bad(path, line, 'invalid sentence id "$raw"');
    return v;
  }

  static FormatException _bad(String path, int line, String why) =>
      FormatException('$path line $line: $why');
}

final class _Sentence {
  const _Sentence(this.id, this.language, this.text, this.username);

  final int id;
  final String language;
  final String text;
  final String? username;

  bool sameAs(_Sentence o) =>
      o.language == language && o.text == text && o.username == username;
}
