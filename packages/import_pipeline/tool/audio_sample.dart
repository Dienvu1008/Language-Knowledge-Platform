// Sample check for pronunciation audio (pm-2-audio task 1): how many core
// Words have Commons recordings in the Kaikki dumps, the license mix of a
// sample of those files (Commons API), and the size of their MP3
// transcodes, to estimate the audio packs before building them.
//
// Usage: dart run tool/audio_sample.dart --packs <dir> --version <v>
//          --sample <n per language> <lang>=<dump.jsonl> ...
// Writes a report to stdout. Makes one request at a time to Commons with a
// descriptive User-Agent (Wikimedia policy).
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sqlite3/sqlite3.dart';

const _userAgent = 'LanguageKnowledgePlatform-audio-sample/0.1 '
    '(https://github.com/Dienvu1008/Language-Knowledge-Platform; '
    'dienvu1008@gmail.com)';

/// Files attached to more lemmas than this are not word recordings (D5).
const _maxLemmasPerFile = 3;
const _maxPerWord = 3;

Future<void> main(List<String> args) async {
  String? opt(String n) {
    final i = args.indexOf(n);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final packs = opt('--packs');
  final version = opt('--version');
  final sample = int.parse(opt('--sample') ?? '200');
  final dumps = <String, List<String>>{};
  for (final a in args) {
    final m = RegExp(r'^([a-z]{2})=(.+)$').firstMatch(a);
    if (m != null) (dumps[m[1]!] ??= []).add(m[2]!);
  }
  if (packs == null || version == null || dumps.isEmpty) {
    stderr.writeln('Usage: dart run tool/audio_sample.dart --packs <dir> '
        '--version <v> [--sample n] <lang>=<dump.jsonl> ...');
    exitCode = 64;
    return;
  }

  final client = HttpClient()..userAgent = _userAgent;
  final rnd = Random(20261217);
  for (final MapEntry(key: lang, value: files) in dumps.entries) {
    final sw = Stopwatch()..start();
    final db = sqlite3.open('$packs/knowledge_$lang-core_$version.sqlite',
        mode: OpenMode.readOnly);
    final core = {
      for (final r in db.select('SELECT DISTINCT lemma FROM lexeme'))
        r.columnAt(0) as String,
    };
    // Traditional spellings point to their Simplified lemma.
    final forms = <String, String>{
      for (final r in db.select("SELECT f.form_text, l.lemma FROM lexeme_form f "
          "JOIN lexeme l ON l.stable_id = f.lexeme_id WHERE f.kind = 'traditional'"))
        r.columnAt(0) as String: r.columnAt(1) as String,
    };
    db.dispose();

    final byWord = <String, Set<String>>{};
    final lemmasOfFile = <String, Set<String>>{};
    final mp3 = <String, String>{};
    var entries = 0, withAudio = 0;
    for (final path in files) {
      await for (final line in File(path)
          .openRead()
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        if (!line.contains('"audio"')) continue;
        final e = jsonDecode(line);
        if (e is! Map || e['lang_code'] != lang) continue;
        entries++;
        var word = e['word'] as String? ?? '';
        word = forms[word] ?? word;
        for (final f in (e['forms'] as List?) ?? const []) {
          if (f is Map && (f['tags'] as List?)?.contains('Simplified-Chinese') == true) {
            word = f['form'] as String? ?? word;
          }
        }
        var any = false;
        for (final s in (e['sounds'] as List?) ?? const []) {
          if (s is! Map) continue;
          final audio = s['audio'];
          if (audio is! String || audio.isEmpty) continue;
          any = true;
          (lemmasOfFile[audio] ??= {}).add(word);
          if (core.contains(word)) (byWord[word] ??= {}).add(audio);
          if (s['mp3_url'] case final String u) mp3[audio] = u;
        }
        if (any) withAudio++;
      }
    }
    final shared = {
      for (final e in lemmasOfFile.entries)
        if (e.value.length > _maxLemmasPerFile) e.key,
    };
    final kept = <String, List<String>>{};
    for (final e in byWord.entries) {
      final fs = (e.value.difference(shared).toList()..sort()).take(_maxPerWord);
      if (fs.isNotEmpty) kept[e.key] = fs.toList();
    }
    final allFiles = {for (final fs in kept.values) ...fs}.toList()..sort();
    stdout.writeln('== $lang: ${core.length} core Words; $withAudio of '
        '$entries entries with sounds; ${shared.length} shared files dropped; '
        '${kept.length} core Words with a recording '
        '(${(100 * kept.length / core.length).toStringAsFixed(1)}%), '
        '${allFiles.length} files (${sw.elapsed.inSeconds} s)');
    stdout.writeln('   shared, e.g.: ${shared.take(5).join(' | ')}');

    // License and size of a sample.
    final pick = (allFiles.toList()..shuffle(rnd)).take(sample).toList();
    final licenses = <String, int>{};
    final sizes = <int>[];
    var durations = 0.0;
    for (var i = 0; i < pick.length; i += 50) {
      final batch = pick.sublist(i, min(i + 50, pick.length));
      final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
        'action': 'query',
        'format': 'json',
        'prop': 'imageinfo',
        'iiprop': 'extmetadata|size',
        'iiextmetadatafilter': 'LicenseShortName|Artist|AttributionRequired',
        'titles': [for (final f in batch) 'File:$f'].join('|'),
      });
      final body = await _get(client, uri);
      final pages = ((jsonDecode(body) as Map)['query'] as Map)['pages'] as Map;
      for (final p in pages.values) {
        final info = ((p as Map)['imageinfo'] as List?)?.firstOrNull as Map?;
        final lic = (((info?['extmetadata'] as Map?)?['LicenseShortName']
                as Map?)?['value'] as String?) ??
            (p.containsKey('missing') ? '(missing)' : '(none)');
        licenses[lic] = (licenses[lic] ?? 0) + 1;
        if (info?['duration'] case final num d) durations += d;
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    for (final f in pick.take(min(pick.length, 60))) {
      final u = mp3[f];
      if (u == null) continue;
      final n = await _contentLength(client, Uri.parse(u));
      if (n != null) sizes.add(n);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    stdout.writeln('   licenses of ${pick.length} sampled files: ${[
      for (final e in licenses.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)))
        '${e.key} ${e.value}',
    ].join(', ')}');
    if (sizes.isNotEmpty) {
      final mean = sizes.reduce((a, b) => a + b) / sizes.length;
      stdout.writeln('   MP3 size: mean ${(mean / 1024).toStringAsFixed(1)} KB over '
          '${sizes.length} files; mean duration '
          '${(durations / max(pick.length, 1)).toStringAsFixed(2)} s; '
          'estimated pack ${(mean * allFiles.length / 1048576).toStringAsFixed(0)} MB');
    }
  }
  client.close();
}

Future<String> _get(HttpClient client, Uri uri) async {
  for (var attempt = 0;; attempt++) {
    try {
      final req = await client.getUrl(uri);
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode == 200) return body;
      if (attempt >= 4) throw HttpException('HTTP ${res.statusCode}', uri: uri);
    } on SocketException {
      if (attempt >= 4) rethrow;
    }
    await Future<void>.delayed(Duration(seconds: 5 * (attempt + 1)));
  }
}

Future<int?> _contentLength(HttpClient client, Uri uri) async {
  try {
    final req = await client.headUrl(uri);
    final res = await req.close();
    await res.drain<void>();
    return res.statusCode == 200 && res.contentLength >= 0
        ? res.contentLength
        : null;
  } on Object {
    return null;
  }
}
