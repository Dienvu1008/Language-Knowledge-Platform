/// Emoji illustrations (media design M4, M9): CLDR annotations, Unicode
/// `emoji-test.txt` groups, Noto artwork, and the rule that matches emoji
/// to core Lexemes.
library;

import 'dart:convert';
import 'dart:io';

/// Annotations of one emoji in one language: short names (`tts`) and
/// keywords (`default`), as CLDR writes them.
final class EmojiAnnotation {
  EmojiAnnotation(this.emoji, this.names, this.keywords);

  final String emoji;
  final List<String> names;
  final List<String> keywords;
}

/// Group and subgroup of an emoji in `emoji-test.txt`.
typedef EmojiGroup = ({String group, String subgroup});

/// A core Lexeme the matcher may give a picture.
typedef LexemeCandidate = ({
  String id,
  String lemma,
  String partOfSpeech,
  int senseCount,
});

/// One picture of a Lexeme: [emoji] at [rank] (0 name, 1 head, 2 flag).
typedef EmojiLink = ({String lexemeId, String emoji, int rank});

/// Rank of a link by the rule that made it (M4).
abstract final class EmojiRule {
  static const name = 0;
  static const head = 1;
  static const flag = 2;
  static const labels = ['name', 'head', 'flag'];
}

/// A keyword attaches a picture only if at most this many emoji carry it.
const maxEmojiPerKeyword = 2;

/// At most this many pictures per Lexeme.
const maxIllustrationsPerLexeme = 3;

/// Code points of [emoji] in lower-case hex joined by `_`, without
/// variation selectors: the key of `emoji-test.txt` and Noto file names.
String emojiKey(String emoji) => [
      for (final r in emoji.runes)
        if (r != 0xFE0F && r != 0xFE0E) r.toRadixString(16),
    ].join('_');

/// Why [emoji] is not used, or null (M4). [group] is its `emoji-test.txt`
/// group; a character without one is not an emoji.
String? excludedReason(String emoji, EmojiGroup? group) {
  final rs = emoji.runes.toList();
  if (rs.any((r) => r >= 0x1F3FB && r <= 0x1F3FF)) return 'skin tone';
  if (rs.any((r) => r >= 0x1F9B0 && r <= 0x1F9B3)) return 'hair';
  if (rs.contains(0x20E3)) return 'keycap';
  if (group == null) return 'not an emoji';
  if (group.group == 'Component') return 'component';
  return null;
}

/// Annotations of [language] from `annotations/<language>/annotations.json`
/// and `annotationsDerived/<language>/annotations.json` anywhere under
/// [cldr] (the CLDR JSON release, or just those files).
Map<String, EmojiAnnotation> readCldrAnnotations(
    Directory cldr, String language) {
  final names = <String, List<String>>{};
  final keywords = <String, List<String>>{};
  final files = [
    for (final f in cldr.listSync(recursive: true).whereType<File>())
      if (_isAnnotationFile(f.path, language)) f,
  ]..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    final root =
        (j['annotations'] ?? j['annotationsDerived']) as Map<String, dynamic>;
    final m = root['annotations'] as Map<String, dynamic>;
    for (final MapEntry(key: e, value: v) in m.entries) {
      final a = v as Map<String, dynamic>;
      void add(Map<String, List<String>> into, String key) {
        final list = into[e] ??= [];
        for (final s in (a[key] as List?) ?? const []) {
          final t = (s as String).trim();
          if (t.isNotEmpty && !list.contains(t)) list.add(t);
        }
      }

      add(names, 'tts');
      add(keywords, 'default');
    }
  }
  return {
    for (final e in {...names.keys, ...keywords.keys})
      e: EmojiAnnotation(e, names[e] ?? const [], keywords[e] ?? const []),
  };
}

bool _isAnnotationFile(String path, String language) {
  final p = path.replaceAll('\\', '/');
  return p.endsWith('/$language/annotations.json') &&
      (p.contains('/annotations/') || p.contains('/annotationsDerived/'));
}

/// Group and subgroup of every emoji in Unicode's `emoji-test.txt`, by
/// [emojiKey]. [version] receives the file's `# Version:` line.
Map<String, EmojiGroup> readEmojiTest(File file,
    {void Function(String version)? version}) {
  final out = <String, EmojiGroup>{};
  var group = '', subgroup = '';
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('# Version:')) {
      version?.call(line.substring(10).trim());
    } else if (line.startsWith('# group: ')) {
      group = line.substring(9).trim();
    } else if (line.startsWith('# subgroup: ')) {
      subgroup = line.substring(12).trim();
    } else if (!line.startsWith('#') && line.contains(';')) {
      final cps = line.substring(0, line.indexOf(';')).trim().split(
          RegExp(r'\s+'));
      final key = [
        for (final c in cps)
          if (c != 'FE0F' && c != 'FE0E')
            int.parse(c, radix: 16).toRadixString(16),
      ].join('_');
      out.putIfAbsent(key, () => (group: group, subgroup: subgroup));
    }
  }
  return out;
}

/// Where a Noto artwork comes from: the emoji set or the flag images.
enum NotoKind { emoji, flag }

/// Noto artwork files by [emojiKey]: `svg/emoji_u<cp>_<cp>.svg` (under `2D/`
/// since the Unicode 18 release) and `third_party/region-flags/svg/<XX>.svg`
/// keyed by the flag's regional indicators.
Map<String, ({File file, NotoKind kind})> readNotoArtwork(Directory noto) {
  final out = <String, ({File file, NotoKind kind})>{};
  final emojiName = RegExp(r'/svg/emoji_u([0-9a-f_]+)\.svg$');
  final flagName = RegExp(r'region-flags/svg/([A-Z]{2})\.svg$');
  final files = noto.listSync(recursive: true).whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final p = f.path.replaceAll('\\', '/');
    final m = emojiName.firstMatch(p);
    if (m != null) {
      final key = m[1]!
          .split('_')
          .map((c) => int.parse(c, radix: 16).toRadixString(16))
          .join('_');
      out[key] = (file: f, kind: NotoKind.emoji);
      continue;
    }
    final fl = flagName.firstMatch(p);
    if (fl != null) {
      final key = [
        for (final c in fl[1]!.codeUnits)
          (0x1F1E6 + c - 0x41).toRadixString(16),
      ].join('_');
      out.putIfAbsent(key, () => (file: f, kind: NotoKind.flag));
    }
  }
  return out;
}

/// The SVG text of [f], or null when it is not an SVG. A symlink that a
/// Windows checkout wrote as a text file holding the target's relative
/// path is followed once.
String? readSvgFile(File f) {
  final s = f.readAsStringSync();
  if (_looksLikeSvg(s)) return s;
  final target = File('${f.parent.path}/${s.trim()}');
  if (s.length < 200 && target.existsSync()) {
    final t = target.readAsStringSync();
    if (_looksLikeSvg(t)) return t;
  }
  return null;
}

bool _looksLikeSvg(String s) => s.contains('<svg') && s.contains('</svg>');

/// Removes the XML declaration, comments, `<metadata>` and whitespace
/// between tags; the drawing is unchanged (M6).
String minifySvg(String s) => s
    .replaceAll(RegExp(r'<\?xml[^>]*\?>'), '')
    .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '')
    .replaceAll(RegExp(r'<metadata>.*?</metadata>', dotAll: true), '')
    .replaceAll(RegExp(r'>\s+<'), '><')
    .trim();

/// The country a flag's short name names: the text after the last colon
/// ("flag: Germany", "cờ: Đức", "旗：德国"), or null.
String? flagCountry(String name) {
  final i = name.lastIndexOf(RegExp(r'[:：]'));
  if (i < 0) return null;
  final c = name.substring(i + 1).trim();
  return c.isEmpty ? null : c;
}

/// Whether [keyword] ends the short name [name] in German (compounds
/// "Luftballon" → "Ballon", or a last word), with at least 3 letters.
bool isGermanHead(String keyword, String name) {
  final k = keyword.toLowerCase(), n = name.toLowerCase();
  return k.length >= 3 && k != n && n.endsWith(k);
}

/// The result of [matchEmoji]: the links and the emoji skipped per reason.
final class EmojiMatches {
  EmojiMatches(this.links, this.skipped);

  final List<EmojiLink> links;
  final Map<String, int> skipped;
}

/// Matches the emoji of one [language] to [lexemes] under rule M4:
/// - name: a short name equals the lemma of a noun, ignoring case;
/// - head (German only): a keyword of at most [maxEmojiPerKeyword] emoji
///   equals the lemma of a noun and ends a short name ([isGermanHead]);
/// - flag: the country of a country flag equals the lemma of a proper
///   name, case-sensitive.
/// Of several Lexemes with the same lemma and part of speech, only the one
/// with the most senses (then the smaller id) is linked. A Lexeme keeps at
/// most [maxIllustrationsPerLexeme] pictures, by rank then emoji key.
EmojiMatches matchEmoji({
  required String language,
  required Map<String, EmojiAnnotation> annotations,
  required Map<String, EmojiGroup> groups,
  required List<LexemeCandidate> lexemes,
}) {
  final skipped = <String, int>{};
  final kept = <EmojiAnnotation>[];
  for (final a in annotations.values) {
    final reason = excludedReason(a.emoji, groups[emojiKey(a.emoji)]);
    if (reason != null) {
      skipped[reason] = (skipped[reason] ?? 0) + 1;
    } else {
      kept.add(a);
    }
  }
  kept.sort((a, b) => emojiKey(a.emoji).compareTo(emojiKey(b.emoji)));

  LexemeCandidate better(LexemeCandidate a, LexemeCandidate b) =>
      a.senseCount != b.senseCount
          ? (a.senseCount > b.senseCount ? a : b)
          : (a.id.compareTo(b.id) <= 0 ? a : b);
  final nouns = <String, LexemeCandidate>{};
  final names = <String, LexemeCandidate>{};
  for (final l in lexemes) {
    if (l.partOfSpeech == 'noun') {
      final k = l.lemma.toLowerCase();
      final old = nouns[k];
      nouns[k] = old == null ? l : better(old, l);
    } else if (l.partOfSpeech == 'name') {
      final old = names[l.lemma];
      names[l.lemma] = old == null ? l : better(old, l);
    }
  }

  final keywordUse = <String, int>{};
  for (final a in kept) {
    for (final k in {for (final k in a.keywords) k.toLowerCase()}) {
      keywordUse[k] = (keywordUse[k] ?? 0) + 1;
    }
  }

  final byLexeme = <String, Map<String, int>>{};
  void link(LexemeCandidate? l, String emoji, int rank) {
    if (l == null) return;
    final m = byLexeme[l.id] ??= {};
    final old = m[emoji];
    if (old == null || rank < old) m[emoji] = rank;
  }

  for (final a in kept) {
    final g = groups[emojiKey(a.emoji)]!;
    if (g.subgroup == 'country-flag') {
      for (final n in a.names) {
        final c = flagCountry(n);
        if (c != null) link(names[c], a.emoji, EmojiRule.flag);
      }
      continue;
    }
    for (final n in a.names) {
      link(nouns[n.toLowerCase()], a.emoji, EmojiRule.name);
    }
    if (language == 'de') {
      for (final k in a.keywords) {
        final lk = k.toLowerCase();
        if (keywordUse[lk]! > maxEmojiPerKeyword) continue;
        if (a.names.any((n) => isGermanHead(k, n))) {
          link(nouns[lk], a.emoji, EmojiRule.head);
        }
      }
    }
  }

  final links = <EmojiLink>[];
  for (final id in byLexeme.keys.toList()..sort()) {
    final entries = byLexeme[id]!.entries.toList()
      ..sort((a, b) => a.value != b.value
          ? a.value.compareTo(b.value)
          : emojiKey(a.key).compareTo(emojiKey(b.key)));
    for (final e in entries.take(maxIllustrationsPerLexeme)) {
      links.add((lexemeId: id, emoji: e.key, rank: e.value));
    }
  }
  return EmojiMatches(links, skipped);
}
