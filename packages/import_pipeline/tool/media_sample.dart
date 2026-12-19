// Sample check for illustrations (media task 1): how many core Lexemes the
// CLDR emoji names match, per rule, how many of the matched emoji have Noto
// artwork, its size, and random matches per rule for a person to review.
//
// Rules measured (design M4 and the changes the first sample suggested):
// - name: the emoji's short name (`tts`) equals a noun lemma;
// - head: a keyword carried by at most 2 emoji equals a noun lemma and is
//   the head of the short name (its last word in en, the end of the name in
//   de and zh, its first word in vi);
// - flag: the country of a flag (short name after "flag:") equals a name or
//   noun lemma;
// - keyword: any keyword carried by at most 2 emoji (the first sample's
//   rule 2, counted only, not linked).
// Characters that are not emoji (not in emoji-test.txt) are excluded.
//
// Usage: dart run tool/media_sample.dart --packs <dir> --version <v>
//          --cldr <dir> --noto <dir> --emoji-test <emoji-test.txt>
//          --out <report.txt> <lang> ...
// Reads local files only.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sqlite3/sqlite3.dart';

const _maxEmojiPerKeyword = 2;
const _maxPerLexeme = 3;
const _rules = ['name', 'head', 'flag'];

Future<void> main(List<String> args) async {
  String? opt(String n) {
    final i = args.indexOf(n);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final packs = opt('--packs');
  final version = opt('--version');
  final cldr = opt('--cldr');
  final noto = opt('--noto');
  final out = opt('--out');
  final emojiTest = opt('--emoji-test');
  final langs = [
    for (final a in args)
      if (RegExp(r'^[a-z]{2}$').hasMatch(a)) a,
  ];
  if ([packs, version, cldr, noto, out, emojiTest].contains(null) ||
      langs.isEmpty) {
    stderr.writeln('Usage: dart run tool/media_sample.dart --packs <dir> '
        '--version <v> --cldr <dir> --noto <dir> --emoji-test <file> '
        '--out <file> <lang> ...');
    exitCode = 64;
    return;
  }
  final w = StringBuffer();
  final groups = _groups(emojiTest!);
  final artwork = _notoFiles(noto!);
  w.writeln('Noto SVG files: ${artwork.length}; emoji in emoji-test: '
      '${groups.length}');
  final rnd = Random(20261219);

  for (final lang in langs) {
    final ann = _annotations(cldr!, lang);
    if (ann.isEmpty) {
      w.writeln('\n== $lang: no CLDR annotations found');
      continue;
    }
    final skipped = <String, int>{};
    final kept = <String, _Ann>{};
    for (final MapEntry(key: e, value: a) in ann.entries) {
      final reason = _excluded(e, groups[_key(e)]);
      if (reason != null) {
        skipped[reason] = (skipped[reason] ?? 0) + 1;
      } else {
        kept[e] = a;
      }
    }
    final keywordUse = <String, int>{};
    for (final a in kept.values) {
      for (final k in a.keywords) {
        keywordUse[k] = (keywordUse[k] ?? 0) + 1;
      }
    }

    final db = sqlite3.open('$packs/knowledge_$lang-core_$version.sqlite',
        mode: OpenMode.readOnly);
    final lexemes = db.select(
        'SELECT stable_id, lemma, part_of_speech FROM lexeme '
        'WHERE language_code = ?',
        [lang]);
    final byLemma = <String, List<Row>>{};
    for (final r in lexemes) {
      (byLemma[_fold(r['lemma'] as String)] ??= []).add(r);
    }
    String pos(Row r) => (r['part_of_speech'] as String?) ?? '-';

    final linked = <String, List<_Match>>{};
    final otherPos = <_Match>[];
    final oldKeyword = <String>{};
    void link(String emoji, String lemma, int rank, Set<String> partsOfSpeech,
        {bool collectOther = false}) {
      for (final r in byLemma[lemma] ?? const <Row>[]) {
        final m = _Match(emoji, rank, r['lemma'] as String, pos(r),
            r['stable_id'] as String);
        if (!partsOfSpeech.contains(m.pos)) {
          if (collectOther) otherPos.add(m);
          continue;
        }
        final list = linked[m.id] ??= [];
        if (!list.any((x) => x.emoji == emoji)) list.add(m);
      }
    }

    for (final MapEntry(key: e, value: a) in kept.entries) {
      if (groups[_key(e)]?.$2 == 'country-flag') {
        for (final t in a.tts) {
          final country = t.split(RegExp(r'[:：]\s*')).last.trim();
          link(e, country, 2, {'name', 'noun'});
        }
        continue;
      }
      for (final t in a.tts) {
        link(e, t, 0, {'noun'}, collectOther: true);
      }
      for (final k in a.keywords) {
        if (keywordUse[k]! > _maxEmojiPerKeyword || a.tts.contains(k)) {
          continue;
        }
        for (final r in byLemma[k] ?? const <Row>[]) {
          if (pos(r) == 'noun') oldKeyword.add(r['stable_id'] as String);
        }
        if (a.tts.any((t) => _isHead(lang, k, t))) link(e, k, 1, {'noun'});
      }
    }
    for (final list in linked.values) {
      list.sort((a, b) => a.rank != b.rank
          ? a.rank.compareTo(b.rank)
          : a.emoji.compareTo(b.emoji));
      if (list.length > _maxPerLexeme) {
        list.removeRange(_maxPerLexeme, list.length);
      }
    }

    final byRule = [0, 0, 0];
    for (final l in linked.values) {
      byRule[l.first.rank]++;
    }
    final nouns = [for (final r in lexemes) if (pos(r) == 'noun') r].length;
    final usedEmoji = {for (final l in linked.values) for (final m in l) m.emoji};
    var withArt = 0, raw = 0, mini = 0;
    final noArt = <String>[];
    for (final e in usedEmoji) {
      final f = artwork[_key(e)];
      final s = f == null ? null : _readSvg(f);
      if (s == null) {
        noArt.add(e);
        continue;
      }
      withArt++;
      raw += utf8.encode(s).length;
      mini += utf8.encode(minifySvg(s)).length;
    }

    w.writeln('\n== $lang');
    w.writeln('CLDR entries: ${ann.length}; kept ${kept.length}; skipped '
        '${_fmt(skipped)}');
    w.writeln('Core lexemes: ${lexemes.length}; nouns: $nouns');
    w.writeln('Linked: ${linked.length} lexemes '
        '(${_pct(linked.length, lexemes.length)} of all); first match by '
        'rule: name ${byRule[0]}, head ${byRule[1]}, flag ${byRule[2]}');
    w.writeln('First sample\'s keyword rule would have matched '
        '${oldKeyword.length} nouns');
    w.writeln('Illustrations: '
        '${linked.values.fold<int>(0, (s, l) => s + l.length)}; emoji used: '
        '${usedEmoji.length}, with Noto artwork $withArt, without '
        '${noArt.length} ${noArt.take(20).join(' ')}');
    if (withArt > 0) {
      w.writeln('SVG: mean ${(raw / withArt / 1024).toStringAsFixed(1)} KB, '
          'minified ${(mini / withArt / 1024).toStringAsFixed(1)} KB, total '
          'minified ${(mini / 1048576).toStringAsFixed(2)} MB');
    }
    final otherCount = <String, int>{};
    for (final m in otherPos) {
      otherCount[m.pos] = (otherCount[m.pos] ?? 0) + 1;
    }
    w.writeln('Name rule on other parts of speech (not linked): '
        '${_fmt(otherCount)}');

    for (var rule = 0; rule < _rules.length; rule++) {
      final ids = [
        for (final MapEntry(key: id, value: l) in linked.entries)
          if (l.first.rank == rule) id
      ]..shuffle(rnd);
      final n = rule == 2 ? 20 : 50;
      w.writeln('-- ${_rules[rule]}: $n random (lemma, pos, emoji, CLDR '
          'name, first sense)');
      for (final id in ids.take(n)) {
        final m = linked[id]!.first;
        final sense = db.select(
            'SELECT definition_text FROM word_sense WHERE lexeme_id = ? '
            'ORDER BY sense_order LIMIT 1',
            [id]);
        final def = sense.isEmpty ? '' : sense.first.columnAt(0) as String;
        w.writeln('${m.lemma}\t${m.pos}\t${m.emoji}\t'
            '${kept[m.emoji]!.tts.join('/')}\t'
            '${def.length > 70 ? '${def.substring(0, 70)}…' : def}'
            '${linked[id]!.length > 1 ? '\t(+${linked[id]!.length - 1})' : ''}');
      }
    }
    otherPos.shuffle(rnd);
    w.writeln('-- name rule, other parts of speech: 30 random (not linked)');
    for (final m in otherPos.take(30)) {
      w.writeln('${m.lemma}\t${m.pos}\t${m.emoji}\t'
          '${kept[m.emoji]!.tts.join('/')}');
    }
    db.dispose();
  }
  File(out!).writeAsStringSync(w.toString());
  stdout.writeln('wrote $out');
}

final class _Ann {
  _Ann(this.tts, this.keywords);
  final List<String> tts;
  final List<String> keywords;
}

final class _Match {
  _Match(this.emoji, this.rank, this.lemma, this.pos, this.id);
  final String emoji;
  final int rank;
  final String lemma;
  final String pos;
  final String id;
}

String _fold(String s) => s.trim().toLowerCase();

/// Whether [keyword] is the head of the short name [tts] in [lang].
bool _isHead(String lang, String keyword, String tts) {
  if (keyword == tts) return true;
  switch (lang) {
    case 'vi':
      return tts.startsWith('$keyword ');
    case 'de':
      // Compounds: the last part names the thing (Fliegenpilz -> Pilz).
      return keyword.length >= 3 &&
          (tts.endsWith(' $keyword') || tts.endsWith(keyword));
    case 'zh':
      return tts.endsWith(keyword);
    default:
      return tts.endsWith(' $keyword');
  }
}

/// Code points of [e] without variation selectors, as Noto names files.
String _key(String e) => [
      for (final r in e.runes)
        if (r != 0xFE0F && r != 0xFE0E) r.toRadixString(16),
    ].join('_');

String? _excluded(String e, (String, String)? group) {
  final rs = e.runes.toList();
  if (rs.any((r) => r >= 0x1F3FB && r <= 0x1F3FF)) return 'skin tone';
  if (rs.any((r) => r >= 0x1F9B0 && r <= 0x1F9B3)) return 'hair';
  if (rs.contains(0x20E3)) return 'keycap';
  if (group == null) return 'not an emoji';
  if (group.$1 == 'Component') return 'component';
  return null;
}

/// Annotations of [lang] from `annotations/<lang>/annotations.json` and
/// `annotationsDerived/<lang>/annotations.json` anywhere under [dir].
Map<String, _Ann> _annotations(String dir, String lang) {
  final out = <String, _Ann>{};
  for (final f in Directory(dir).listSync(recursive: true).whereType<File>()) {
    final p = f.path.replaceAll('\\', '/');
    if (!p.endsWith('/$lang/annotations.json')) continue;
    if (!p.contains('/annotations/') && !p.contains('/annotationsDerived/')) {
      continue;
    }
    final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    final root = (j['annotations'] ?? j['annotationsDerived'])
        as Map<String, dynamic>;
    final m = root['annotations'] as Map<String, dynamic>;
    for (final MapEntry(key: e, value: v) in m.entries) {
      final a = v as Map<String, dynamic>;
      List<String> l(String k) =>
          [for (final s in (a[k] as List?) ?? const []) _fold(s as String)];
      final prev = out[e];
      out[e] = _Ann({...?prev?.tts, ...l('tts')}.toList(),
          {...?prev?.keywords, ...l('default')}.toList());
    }
  }
  return out;
}

/// Noto artwork by code-point key: `svg/emoji_u<cp>_<cp>.svg` (under `2D/`
/// in current releases), and flags from `third_party/region-flags/svg/<XX>.svg`
/// keyed by their regional indicators.
Map<String, File> _notoFiles(String dir) {
  final out = <String, File>{};
  final emojiName = RegExp(r'emoji_u([0-9a-f_]+)\.svg$');
  final flagName = RegExp(r'region-flags/svg/([A-Z]{2})\.svg$');
  for (final f in Directory(dir).listSync(recursive: true).whereType<File>()) {
    final p = f.path.replaceAll('\\', '/');
    final m = emojiName.firstMatch(p);
    if (m != null && p.contains('/svg/')) {
      out[m[1]!
          .split('_')
          .map((c) => int.parse(c, radix: 16).toRadixString(16))
          .join('_')] = f;
      continue;
    }
    final fl = flagName.firstMatch(p);
    if (fl != null) {
      final k = [
        for (final c in fl[1]!.codeUnits) (0x1F1E6 + c - 0x41).toRadixString(16)
      ].join('_');
      out.putIfAbsent(k, () => f);
    }
  }
  return out;
}

/// The SVG text of [f]; a symlink extracted on Windows as a text file
/// holding the target's relative path is followed once.
String? _readSvg(File f) {
  final s = f.readAsStringSync();
  if (s.contains('<svg')) return s;
  final target = File('${f.parent.path}/${s.trim()}');
  if (s.length < 200 && target.existsSync()) {
    final t = target.readAsStringSync();
    if (t.contains('<svg')) return t;
  }
  return null;
}

/// Group and subgroup of each emoji from Unicode's `emoji-test.txt`.
Map<String, (String, String)> _groups(String path) {
  final out = <String, (String, String)>{};
  var group = '', subgroup = '';
  for (final line in File(path).readAsLinesSync()) {
    if (line.startsWith('# group: ')) {
      group = line.substring(9).trim();
      continue;
    }
    if (line.startsWith('# subgroup: ')) {
      subgroup = line.substring(12).trim();
      continue;
    }
    final i = line.indexOf(';');
    if (line.startsWith('#') || i < 0) continue;
    final cps = line.substring(0, i).trim().split(RegExp(r'\s+'));
    final key = [
      for (final c in cps)
        if (c != 'FE0F' && c != 'FE0E') int.parse(c, radix: 16).toRadixString(16)
    ].join('_');
    out.putIfAbsent(key, () => (group, subgroup));
  }
  return out;
}

/// Removes the XML declaration, comments, `<metadata>` and whitespace
/// between tags; the drawing is unchanged.
String minifySvg(String s) => s
    .replaceAll(RegExp(r'<\?xml[^>]*\?>'), '')
    .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '')
    .replaceAll(RegExp(r'<metadata>.*?</metadata>', dotAll: true), '')
    .replaceAll(RegExp(r'>\s+<'), '><')
    .trim();

String _fmt(Map<String, int> m) => m.isEmpty
    ? '-'
    : [for (final e in m.entries) '${e.key} ${e.value}'].join(', ');

String _pct(int a, int b) =>
    b == 0 ? '-' : '${(100 * a / b).toStringAsFixed(1)}%';
