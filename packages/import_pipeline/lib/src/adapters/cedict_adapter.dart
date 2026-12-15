import 'dart:convert';
import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';

import '../license_gate.dart';
import '../model.dart';
import '../record_schema.dart';

/// Default provenance source name of CC-CEDICT records.
const String cedictSourceName = 'cedict';

/// License of CC-CEDICT (https://www.mdbg.net/chinese/dictionary?page=cedict).
const SourceLicenseEntry cedictLicenseEntry = SourceLicenseEntry(
  licenseId: 'CC-BY-SA-4.0',
  attributionText: 'CC-CEDICT (https://www.mdbg.net/chinese/dictionary?page=cc-cedict). '
      'Licensed under CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/).',
);

/// Part of speech of a record whose source gives none (CC-CEDICT). A merged
/// Lexeme takes the part of speech of a source that has one (D2).
const String unknownPartOfSpeech = 'unknown';

/// One parsed CC-CEDICT line.
final class CedictEntry {
  const CedictEntry(this.traditional, this.simplified, this.pinyin, this.glosses);

  final String traditional;
  final String simplified;

  /// As in the file, with tone numbers (`xue2 xi2`).
  final String pinyin;
  final List<String> glosses;

  @override
  bool operator ==(Object other) =>
      other is CedictEntry &&
      other.traditional == traditional &&
      other.simplified == simplified &&
      other.pinyin == pinyin &&
      const ListEquality().equals(other.glosses, glosses);

  @override
  int get hashCode => Object.hash(traditional, simplified, pinyin, glosses.length);

  @override
  String toString() => '$traditional $simplified [$pinyin] /${glosses.join('/')}/';
}

/// Minimal list equality, to keep the package's dependencies.
final class ListEquality {
  const ListEquality();
  bool equals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

final RegExp _line = RegExp(r'^(\S+) (\S+) \[([^\]]*)\] /(.*)/\s*$');

/// Parses one CC-CEDICT line (`學習 学习 [xue2 xi2] /to learn/to study/`).
/// Returns null for a comment or blank line; throws [FormatException] for
/// any other line that does not have the format.
CedictEntry? parseCedictLine(String line) {
  final t = line.trimRight();
  if (t.isEmpty || t.startsWith('#')) return null;
  final m = _line.firstMatch(t);
  if (m == null) throw FormatException('Not a CC-CEDICT line: $t');
  final glosses = [
    for (final g in m.group(4)!.split('/'))
      if (g.trim().isNotEmpty) g.trim(),
  ];
  if (glosses.isEmpty) throw FormatException('No gloss: $t');
  return CedictEntry(m.group(1)!, m.group(2)!, m.group(3)!.trim(), glosses);
}

/// Import_Adapter for CC-CEDICT (chinese-language task 2.2).
///
/// Reads `cedict_1_0_ts_utf-8_mdbg.txt` (or its `.gz`) from
/// [SourceConfig.inputPath] or `options.inputPaths`. Each line becomes a
/// Chinese Lexeme with the Simplified lemma (D1), the Traditional spelling
/// as a `traditional` form when it differs, the pinyin with tone marks as a
/// `romanization` form (D3), and one English sense per gloss. CC-CEDICT has
/// no part of speech; the publisher's Chinese merge key joins its entries
/// with the Wiktionary ones (D2). Lines that do not parse are counted in
/// [malformedLines] and skipped.
class CedictAdapter implements ImportAdapter {
  CedictAdapter({this.sourceName = cedictSourceName});

  factory CedictAdapter.fromOptions(Map<String, Object?> options) =>
      CedictAdapter(
          sourceName: options['sourceName'] as String? ?? cedictSourceName);

  @override
  final String sourceName;

  /// Lines skipped because they did not parse, in the last [read].
  int malformedLines = 0;

  static final LanguageCode _zh = LanguageCode('zh');

  @override
  Stream<RawRecord> read(SourceConfig config) async* {
    final listed = config.options['inputPaths'];
    final paths = switch (listed) {
      final List<Object?> l => [for (final p in l) p! as String],
      null => [if (config.inputPath case final String p) p],
      _ => throw const FormatException('options.inputPaths must be a list'),
    };
    if (paths.isEmpty) throw ArgumentError.notNull('SourceConfig.inputPath');
    malformedLines = 0;
    final seen = <String>{};
    for (final path in paths) {
      Stream<List<int>> bytes = File(path).openRead();
      if (path.endsWith('.gz')) bytes = bytes.transform(gzip.decoder);
      await for (final line
          in bytes.transform(utf8.decoder).transform(const LineSplitter())) {
        final CedictEntry? e;
        try {
          e = parseCedictLine(line);
        } on FormatException {
          malformedLines++;
          continue;
        }
        if (e == null) continue;
        for (final r in mapEntry(e, seenLexemeKeys: seen)) {
          yield r;
        }
      }
    }
  }

  /// Raw records of one entry. [seenLexemeKeys] makes keys unique across
  /// the file (an entry repeated with the same spelling and pinyin gets a
  /// `~n` suffix).
  List<RawRecord> mapEntry(CedictEntry e, {Set<String>? seenLexemeKeys}) {
    var key = 'zh/${e.simplified}/${e.pinyin.replaceAll(' ', '_')}';
    if (seenLexemeKeys != null) {
      var candidate = key;
      for (var n = 2; !seenLexemeKeys.add(candidate); n++) {
        candidate = '$key~$n';
      }
      key = candidate;
    }
    final pinyin = pinyinWithToneMarks(e.pinyin);
    return [
      RawRecord(
        entityType: EntityTypes.lexeme,
        sourceRecordKey: key,
        languageCode: _zh,
        fields: {
          'lemma': e.simplified,
          'partOfSpeech': unknownPartOfSpeech,
          'pinyin': pinyin,
          'forms': [
            if (e.traditional != e.simplified) [e.traditional, 'traditional'],
            if (pinyin.isNotEmpty) [pinyin, 'romanization'],
          ],
          'senseTags': [for (final _ in e.glosses) <String>[]],
          // No proper-noun flag: a surname line (刑 [Xing2]) merges with the
          // common word of the same pinyin (D2), which must not be demoted.
        },
      ),
      for (final (i, g) in e.glosses.indexed)
        RawRecord(
          entityType: EntityTypes.wordSense,
          sourceRecordKey: '$key#s$i',
          languageCode: _zh,
          fields: {
            'lexemeKey': key,
            'definitionText': g,
            'definitionLanguageCode': 'en',
            'senseOrder': i,
          },
        ),
    ];
  }
}
