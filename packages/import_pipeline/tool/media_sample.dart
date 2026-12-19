// Sample check for illustrations (media task 1): how many core Lexemes the
// CLDR emoji names match under rules 1 and 2 of design M4, by part of
// speech, how many of the matched emoji have Noto artwork, its size, and
// 100 random matches per language for a person to review.
//
// Usage: dart run tool/media_sample.dart --packs <dir> --version <v>
//          --cldr <dir> --noto <dir> [--emoji-test <emoji-test.txt>]
//          --out <report.txt> <lang> ...
// Reads local files only.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sqlite3/sqlite3.dart';

/// Parts of speech linked in the first version (M4).
const _linked = {'noun', 'name'};

/// A keyword attaches a picture only if at most this many emoji carry it.
const _maxEmojiPerKeyword = 2;
const _maxPerLexeme = 3;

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
  if ([packs, version, cldr, noto, out].contains(null) || langs.isEmpty) {
    stderr.writeln('Usage: dart run tool/media_sample.dart --packs <dir> '
        '--version <v> --cldr <dir> --noto <dir> [--emoji-test <file>] '
        '--out <file> <lang> ...');
    exitCode = 64;
    return;
  }
  final w = StringBuffer();
  final groups = emojiTest == null ? <String, String>{} : _groups(emojiTest);
  final artwork = _notoFiles(noto!);
  w.writeln('Noto SVG files: ${artwork.length}; emoji-test groups: '
      '${groups.length}');
  final rnd = Random(20261219);

  for (final lang in langs) {
    final ann = _annotations(cldr!, lang);
    if (ann.isEmpty) {
      w.writeln('\n== $lang: no CLDR annotations found');
      continue;
    }
    // Exclusions (M4) and counts per reason.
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

    // Matches of every part of speech, so the report shows what other
    // parts of speech would add.
    final matches = <String, List<_Match>>{};
    for (final MapEntry(key: e, value: a) in kept.entries) {
      void add(String lemma, int rank) {
        for (final r in byLemma[lemma] ?? const <Row>[]) {
          final id = r['stable_id'] as String;
          final list = matches[id] ??= [];
          if (list.any((m) => m.emoji == e)) continue;
          list.add(_Match(e, rank, r['lemma'] as String,
              (r['part_of_speech'] as String?) ?? '-', id));
        }
      }

      for (final t in a.tts) {
        add(t, 0);
      }
      for (final k in a.keywords) {
        if (keywordUse[k]! <= _maxEmojiPerKeyword && !a.tts.contains(k)) {
          add(k, 1);
        }
      }
    }
    for (final list in matches.values) {
      list.sort((a, b) => a.rank != b.rank
          ? a.rank.compareTo(b.rank)
          : a.emoji.compareTo(b.emoji));
      if (list.length > _maxPerLexeme) list.removeRange(_maxPerLexeme, list.length);
    }

    final posCount = <String, int>{};
    for (final r in lexemes) {
      final p = (r['part_of_speech'] as String?) ?? '-';
      posCount[p] = (posCount[p] ?? 0) + 1;
    }
    final matchedByPos = <String, int>{};
    final rule = [0, 0];
    final linked = <String, List<_Match>>{};
    for (final MapEntry(key: id, value: list) in matches.entries) {
      final pos = list.first.pos;
      matchedByPos[pos] = (matchedByPos[pos] ?? 0) + 1;
      if (_linked.contains(pos)) {
        linked[id] = list;
        rule[list.first.rank]++;
      }
    }
    final usedEmoji = {for (final l in linked.values) for (final m in l) m.emoji};
    var withArt = 0, raw = 0, mini = 0;
    final noArt = <String>[];
    for (final e in usedEmoji) {
      final f = artwork[_key(e)];
      if (f == null) {
        noArt.add(e);
        continue;
      }
      final s = _readSvg(f);
      if (s == null) {
        noArt.add(e);
        continue;
      }
      withArt++;
      raw += utf8.encode(s).length;
      mini += utf8.encode(minifySvg(s)).length;
    }
    final linkedTotal = [
      for (final r in lexemes)
        if (_linked.contains(r['part_of_speech'])) r
    ].length;

    w.writeln('\n== $lang');
    w.writeln('CLDR emoji: ${ann.length}; kept ${kept.length}; skipped '
        '${_fmt(skipped)}');
    w.writeln('Core lexemes: ${lexemes.length}; noun+name: $linkedTotal');
    w.writeln('Linked (noun+name): ${linked.length} lexemes '
        '(${_pct(linked.length, linkedTotal)} of noun+name, '
        '${_pct(linked.length, lexemes.length)} of all); rule 1 first: '
        '${rule[0]}, rule 2 only: ${rule[1]}');
    w.writeln('Illustrations: '
        '${linked.values.fold<int>(0, (s, l) => s + l.length)}; emoji used: '
        '${usedEmoji.length}, with Noto artwork $withArt, without '
        '${noArt.length} ${noArt.take(20).join(' ')}');
    if (withArt > 0) {
      w.writeln('SVG: mean ${(raw / withArt / 1024).toStringAsFixed(1)} KB, '
          'minified ${(mini / withArt / 1024).toStringAsFixed(1)} KB, total '
          'minified ${(mini / 1048576).toStringAsFixed(2)} MB');
    }
    final byPos = [
      for (final e in (matchedByPos.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value))))
        '${e.key} ${e.value} (${posCount[e.key]})'
    ].join(', ');
    w.writeln('Matched lexemes by part of speech (core count): $byPos');
    if (groups.isNotEmpty) {
      final byGroup = <String, int>{};
      for (final e in usedEmoji) {
        final g = groups[_key(e)] ?? '?';
        byGroup[g] = (byGroup[g] ?? 0) + 1;
      }
      w.writeln('Emoji used by group: ${_fmt(byGroup)}');
    }

    w.writeln('-- 100 random linked matches (lemma, pos, emoji, rule, '
        'CLDR name, first sense)');
    final ids = linked.keys.toList()..shuffle(rnd);
    for (final id in ids.take(100)) {
      final m = linked[id]!.first;
      final sense = db.select(
          'SELECT definition_text FROM word_sense WHERE lexeme_id = ? '
          'ORDER BY sense_order LIMIT 1',
          [id]);
      final def = sense.isEmpty ? '' : sense.first.columnAt(0) as String;
      w.writeln('${m.lemma}\t${m.pos}\t${m.emoji}\t${m.rank + 1}\t'
          '${kept[m.emoji]!.tts.join('/')}\t'
          '${def.length > 70 ? '${def.substring(0, 70)}…' : def}'
          '${linked[id]!.length > 1 ? '\t(+${linked[id]!.length - 1})' : ''}');
    }
    final other = [
      for (final l in matches.values)
        if (!_linked.contains(l.first.pos)) l.first
    ]..shuffle(rnd);
    w.writeln('-- 30 random matches of other parts of speech (not linked)');
    for (final m in other.take(30)) {
      w.writeln('${m.lemma}\t${m.pos}\t${m.emoji}\t${m.rank + 1}\t'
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

/// Code points of [e] without variation selectors, as Noto names files.
String _key(String e) => [
      for (final r in e.runes)
        if (r != 0xFE0F && r != 0xFE0E) r.toRadixString(16),
    ].join('_');

String? _excluded(String e, String? group) {
  final rs = e.runes.toList();
  if (rs.any((r) => r >= 0x1F3FB && r <= 0x1F3FF)) return 'skin tone';
  if (rs.any((r) => r >= 0x1F9B0 && r <= 0x1F9B3)) return 'hair';
  if (rs.contains(0x20E3)) return 'keycap';
  if (rs.length == 1 && rs.first >= 0x1F1E6 && rs.first <= 0x1F1FF) {
    return 'regional indicator';
  }
  if (group == 'Component') return 'component';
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
      out[e] = _Ann(
          {...?prev?.tts, ...l('tts')}.toList(),
          {...?prev?.keywords, ...l('default')}.toList());
    }
  }
  return out;
}

/// Noto artwork by code-point key: `svg/emoji_u<cp>_<cp>.svg`, and flags
/// from `third_party/region-flags/**/<XX>.svg` keyed by their regional
/// indicators.
Map<String, File> _notoFiles(String dir) {
  final out = <String, File>{};
  final emojiName = RegExp(r'emoji_u([0-9a-f_]+)\.svg$');
  final flagName = RegExp(r'region-flags/(?:[a-z-]+/)?([A-Z]{2})\.svg$');
  for (final f in Directory(dir).listSync(recursive: true).whereType<File>()) {
    final p = f.path.replaceAll('\\', '/');
    final m = emojiName.firstMatch(p);
    if (m != null && p.contains('/svg/')) {
      out[m[1]!.split('_').map((c) => int.parse(c, radix: 16).toRadixString(16)).join('_')] = f;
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

/// Group of each emoji from Unicode's `emoji-test.txt`.
Map<String, String> _groups(String path) {
  final out = <String, String>{};
  var group = '';
  for (final line in File(path).readAsLinesSync()) {
    if (line.startsWith('# group: ')) {
      group = line.substring(9).trim();
      continue;
    }
    final i = line.indexOf(';');
    if (line.startsWith('#') || i < 0) continue;
    final cps = line.substring(0, i).trim().split(RegExp(r'\s+'));
    final key = [
      for (final c in cps)
        if (c != 'FE0F' && c != 'FE0E') int.parse(c, radix: 16).toRadixString(16)
    ].join('_');
    out.putIfAbsent(key, () => group);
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
