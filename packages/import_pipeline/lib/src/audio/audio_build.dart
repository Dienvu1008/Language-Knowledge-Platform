/// Building audio packs from Commons recordings (pm-2-audio tasks 2.2,
/// 3.2, 3.3): choosing the recordings of core Words, downloading their MP3
/// transcodes, re-encoding them small, and writing `<lang>-audio` packs.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// A recording named by the release metadata (`lexeme_audio`).
typedef AudioRow = ({
  String lexemeId,
  String lemma,
  String file,
  String region,
  int rank,
});

/// A recording chosen for a core lexeme.
typedef ChosenRecording = ({
  String lexemeId,
  String file,
  String region,
  int rank,
});

/// Files the dictionary attaches to more lemmas than this are not word
/// recordings (tone samples, "De-der.ogg" for several articles; D5).
const maxLemmasPerRecording = 3;

/// Recordings kept per lexeme and region (D5).
const recordingsPerRegion = 3;

/// Longer recordings are not single words (one English file in the sample
/// lasts about 30 minutes).
const maxRecordingSeconds = 10.0;

/// Chooses the recordings of the [core] lexemes from [rows], the
/// recordings of every lexeme of one language (D5): a file attached to more
/// than [maxLemmasPerRecording] different lemmas is dropped, and each
/// lexeme keeps its first [recordingsPerRegion] files per region in rank
/// order. The result is sorted by lexeme, then rank.
List<ChosenRecording> chooseRecordings(Iterable<AudioRow> rows, Set<String> core,
    {int maxLemmas = maxLemmasPerRecording, int perRegion = recordingsPerRegion}) {
  final all = rows.toList();
  final lemmasOf = <String, Set<String>>{};
  for (final r in all) {
    (lemmasOf[r.file] ??= {}).add(r.lemma);
  }
  final byLexeme = <String, List<AudioRow>>{};
  for (final r in all) {
    if (!core.contains(r.lexemeId)) continue;
    if (lemmasOf[r.file]!.length > maxLemmas) continue;
    (byLexeme[r.lexemeId] ??= []).add(r);
  }
  final out = <ChosenRecording>[];
  for (final id in byLexeme.keys.toList()..sort()) {
    final list = byLexeme[id]!
      ..sort((a, b) {
        final c = a.rank.compareTo(b.rank);
        return c != 0 ? c : a.file.compareTo(b.file);
      });
    final perRegionCount = <String, int>{};
    final seen = <String>{};
    var rank = 0;
    for (final r in list) {
      if (!seen.add(r.file)) continue;
      final n = perRegionCount[r.region] ?? 0;
      if (n >= perRegion) continue;
      perRegionCount[r.region] = n + 1;
      out.add((lexemeId: id, file: r.file, region: r.region, rank: rank++));
    }
  }
  return out;
}

/// The URL of the MP3 Wikimedia serves for Commons file [file]: the file
/// itself when it is an MP3, else its MP3 transcode. Commons stores a file
/// under the first one and two hex digits of the MD5 of its normalized title:
/// spaces as underscores and the first letter upper-cased (Wiktionary often
/// writes `en-us-kneel.ogg` for the stored `En-us-kneel.ogg`).
Uri commonsMp3Url(String file) {
  final name = commonsTitle(file);
  final h = md5.convert(utf8.encode(name)).toString();
  final enc = _encodePathSegment(name);
  final base = 'https://upload.wikimedia.org/wikipedia/commons';
  return Uri.parse(name.toLowerCase().endsWith('.mp3')
      ? '$base/${h[0]}/${h.substring(0, 2)}/$enc'
      : '$base/transcoded/${h[0]}/${h.substring(0, 2)}/$enc/$enc.mp3');
}

/// Commons file name [file] as MediaWiki stores it: spaces as underscores,
/// the first character upper-cased when its upper case is one character.
String commonsTitle(String file) {
  final name = file.trim().replaceAll(' ', '_');
  if (name.isEmpty) return name;
  final first = String.fromCharCode(name.runes.first);
  final upper = first.toUpperCase();
  final rest = name.substring(first.length);
  return (upper.runes.length == 1 ? upper : first) + rest;
}

/// [Uri.encodeComponent] plus `!'()*`, as in the dump's `mp3_url`.
String _encodePathSegment(String s) => Uri.encodeComponent(s)
    .replaceAll('!', '%21')
    .replaceAll("'", '%27')
    .replaceAll('(', '%28')
    .replaceAll(')', '%29')
    .replaceAll('*', '%2A');

/// Cache file name of [file] (file names may hold characters Windows
/// forbids).
String cacheKey(String file) => sha1.convert(utf8.encode(file)).toString();

/// Downloads MP3s into `<dir>/mp3`, one at a time with [pause] between
/// requests, writing to a `.part` file first so that an interrupted run
/// resumes without a broken file (Requirement 1.5, D7). [fetch] returns
/// the bytes, or null when the server has no such file.
final class Mp3Downloads {
  Mp3Downloads({
    required this.directory,
    required this.fetch,
    this.pause = const Duration(milliseconds: 100),
  }) {
    Directory('${directory.path}/mp3').createSync(recursive: true);
  }

  final Directory directory;
  final Future<Uint8List?> Function(Uri uri) fetch;
  final Duration pause;
  int requests = 0;

  File fileFor(String file) => File('${directory.path}/mp3/${cacheKey(file)}.mp3');

  File _missingMarker(String file) =>
      File('${directory.path}/mp3/${cacheKey(file)}.missing');

  /// The downloaded MP3 of Commons file [file], or null if the server has
  /// none (remembered with the URL tried, so it is not asked again unless
  /// the URL changes).
  Future<File?> get(String file) async {
    final out = fileFor(file);
    if (out.existsSync()) return out;
    final url = commonsMp3Url(file);
    final marker = _missingMarker(file);
    if (marker.existsSync() && marker.readAsStringSync() == '$url') {
      return null;
    }
    if (requests > 0) await Future<void>.delayed(pause);
    requests++;
    final bytes = await fetch(url);
    if (bytes == null || bytes.isEmpty) {
      marker.writeAsStringSync('$url');
      return null;
    }
    if (marker.existsSync()) marker.deleteSync();
    final part = File('${out.path}.part')..writeAsBytesSync(bytes, flush: true);
    part.renameSync(out.path);
    return out;
  }
}

/// A GET returning the body bytes, null on 404, retrying other failures
/// with back-off; sends the Commons User-Agent set on [client].
Future<Uint8List?> Function(Uri) bytesFetcher(HttpClient client) => (uri) async {
      for (var attempt = 0;; attempt++) {
        try {
          final res = await (await client.getUrl(uri)).close();
          if (res.statusCode == 404) {
            await res.drain<void>();
            return null;
          }
          final b = BytesBuilder(copy: false);
          await for (final chunk in res) {
            b.add(chunk);
          }
          if (res.statusCode == 200) return b.takeBytes();
          if (res.statusCode < 500 && res.statusCode != 429) return null;
          if (attempt >= 5) return null;
        } on SocketException {
          if (attempt >= 5) rethrow;
        } on HttpException {
          if (attempt >= 5) rethrow;
        }
        await Future<void>.delayed(Duration(seconds: 5 << attempt));
      }
    };

/// Re-encodes an MP3 for a pack: mono, 22.05 kHz, 32 kbit/s (approved by
/// the user, 2026-12-17), without metadata, so the same input gives the
/// same bytes.
typedef AudioEncoder = Future<Uint8List> Function(File input, File output);

/// ffmpeg arguments of the pack encoding.
List<String> ffmpegArgs(String input, String output) => [
      '-hide_banner', '-loglevel', 'error', '-nostdin', '-y',
      '-i', input,
      '-vn', '-ac', '1', '-ar', '22050',
      '-codec:a', 'libmp3lame', '-b:a', '32k',
      '-map_metadata', '-1', '-id3v2_version', '0', '-write_xing', '0',
      '-fflags', '+bitexact', '-flags:a', '+bitexact',
      output,
    ];

/// An [AudioEncoder] running [ffmpeg].
AudioEncoder ffmpegEncoder(String ffmpeg) => (input, output) async {
      final part = '${output.path}.part.mp3';
      final r = await Process.run(ffmpeg, ffmpegArgs(input.path, part));
      if (r.exitCode != 0) {
        final f = File(part);
        if (f.existsSync()) f.deleteSync();
        throw ProcessException(ffmpeg, const [], '${r.stderr}'.trim(), r.exitCode);
      }
      File(part).renameSync(output.path);
      return output.readAsBytesSync();
    };

/// Encoded files in `<dir>/enc32`, made once each with [encoder].
final class EncodedCache {
  EncodedCache({required this.directory, required this.encoder}) {
    Directory('${directory.path}/enc32').createSync(recursive: true);
  }

  final Directory directory;
  final AudioEncoder encoder;

  Future<Uint8List> get(String file, File mp3) async {
    final out = File('${directory.path}/enc32/${cacheKey(file)}.mp3');
    if (out.existsSync()) return out.readAsBytesSync();
    return encoder(mp3, out);
  }
}
