// Downloads a published Dataset_Release from GitHub, decompresses it while
// downloading and checks the SHA-256 against release_manifest.json.
//
//   dart run example/download_release.dart [--tag data-2026.12.08] [--out <dir>] [--force]
//
// Default output: example/data/. The database is about 3.7 GB after
// decompressing (1.25 GB download). Put it on an SSD: on a spinning disk the
// first queries after opening take seconds.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

const _repo = 'Dienvu1008/Language-Knowledge-Platform';

Future<void> main(List<String> args) async {
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final tag = opt('--tag') ?? 'data-2026.12.08';
  final out = Directory(
      opt('--out') ?? Directory.fromUri(Platform.script.resolve('data/')).path)
    ..createSync(recursive: true);
  final base = 'https://github.com/$_repo/releases/download/$tag';
  final client = HttpClient()..userAgent = 'lexicon_sdk-example';

  try {
    final manifestText =
        utf8.decode(await _get(client, '$base/release_manifest.json'));
    final manifest = jsonDecode(manifestText) as Map<String, Object?>;
    final dbName = manifest['databaseFile']! as String;
    final checksum = manifest['checksum']! as String;
    File('${out.path}${Platform.pathSeparator}release_manifest.json')
        .writeAsStringSync(manifestText);
    File('${out.path}${Platform.pathSeparator}LICENSE-DATA.txt')
        .writeAsBytesSync(await _get(client, '$base/LICENSE-DATA.txt'));

    final target = File('${out.path}${Platform.pathSeparator}$dbName');
    if (target.existsSync() && !args.contains('--force')) {
      stdout.writeln('Checking existing ${target.path} ...');
      if (await _sha256(target) == checksum) {
        stdout.writeln('Already downloaded and verified.');
        return;
      }
      stdout.writeln('Checksum differs; downloading again.');
    }

    // Download the compressed file first, resuming after dropped
    // connections, then decompress and hash it locally.
    final gz = File('${target.path}.gz.part');
    if (args.contains('--force') && gz.existsSync()) gz.deleteSync();
    await _download(client, '$base/$dbName.gz', gz);

    stdout.writeln('Decompressing and verifying ...');
    final part = File('${target.path}.part');
    final sink = part.openWrite();
    final digest = _DigestSink();
    final hash = sha256.startChunkedConversion(digest);
    await for (final chunk in gz.openRead().transform(gzip.decoder)) {
      hash.add(chunk);
      sink.add(chunk);
    }
    hash.close();
    await sink.close();
    if (digest.value.toString() != checksum) {
      part.deleteSync();
      stderr.writeln(
          'Checksum mismatch: expected $checksum, got ${digest.value}.');
      exitCode = 1;
      return;
    }
    if (target.existsSync()) target.deleteSync();
    part.renameSync(target.path);
    gz.deleteSync();
    stdout
      ..writeln('Verified SHA-256 $checksum')
      ..writeln(
          'Saved ${target.path} (${target.lengthSync() ~/ (1024 * 1024)} MB)')
      ..writeln(
          'License: CC BY-SA 4.0, see ${out.path}${Platform.pathSeparator}LICENSE-DATA.txt');
  } on Exception catch (e) {
    stderr.writeln('Download failed: $e');
    stderr.writeln('Run the same command again to resume.');
    exitCode = 1;
  } finally {
    client.close();
  }
}

/// Downloads [url] into [file], resuming with an HTTP Range request when a
/// partial file exists or the connection drops. A connection that delivers
/// nothing for 60 seconds counts as dropped. Gives up after 8 attempts.
Future<void> _download(HttpClient client, String url, File file) async {
  const attempts = 8;
  for (var attempt = 1;; attempt++) {
    final have = file.existsSync() ? file.lengthSync() : 0;
    try {
      final request = await client.getUrl(Uri.parse(url));
      if (have > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$have-');
      }
      final response = await request.close();
      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
        await response.drain<void>();
        return; // Already complete.
      }
      final resumed = response.statusCode == HttpStatus.partialContent;
      if (!resumed && response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode} for $url');
      }
      final start = resumed ? have : 0;
      final total =
          response.contentLength < 0 ? -1 : start + response.contentLength;
      stdout.writeln(resumed
          ? 'Resuming at ${start ~/ (1024 * 1024)} MB (attempt $attempt)'
          : 'Downloading $url');
      final sink =
          file.openWrite(mode: resumed ? FileMode.append : FileMode.write);
      var received = start;
      var lastReport = start;
      final watch = Stopwatch()..start();
      try {
        await for (final chunk
            in response.timeout(const Duration(seconds: 60))) {
          sink.add(chunk);
          received += chunk.length;
          if (received - lastReport >= 50 * 1024 * 1024) {
            lastReport = received;
            final pct = total > 0
                ? ' (${(100 * received / total).toStringAsFixed(0)}%)'
                : '';
            stdout.writeln('  ${received ~/ (1024 * 1024)} MB$pct, '
                '${watch.elapsed.inSeconds} s');
          }
        }
      } finally {
        await sink.close();
      }
      if (total > 0 && received < total) {
        throw HttpException('Connection ended at $received of $total bytes');
      }
      stdout.writeln('  ${received ~/ (1024 * 1024)} MB downloaded');
      return;
    } on Exception catch (e) {
      if (e is! IOException && e is! TimeoutException) rethrow;
      if (attempt >= attempts) rethrow;
      stdout.writeln('  connection problem ($e); retrying in ${attempt * 3} s');
      await Future<void>.delayed(Duration(seconds: attempt * 3));
    }
  }
}

Future<List<int>> _get(HttpClient client, String url) async {
  final response = await (await client.getUrl(Uri.parse(url))).close();
  if (response.statusCode != HttpStatus.ok) {
    throw HttpException('HTTP ${response.statusCode} for $url');
  }
  final bytes = <int>[];
  await response.forEach(bytes.addAll);
  return bytes;
}

Future<String> _sha256(File file) async =>
    (await sha256.bind(file.openRead()).first).toString();

final class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
