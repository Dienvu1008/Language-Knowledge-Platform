// Downloads the assets of a Dataset_Release published as a GitHub release.
// Three layouts, told apart by their files:
//
// - packs: `catalog.json` and one `.sqlite` file per pack, not compressed
//   (`data-2026.12.18`). The packs asked for and their dependencies are
//   downloaded and checked against the catalog's size and SHA-256.
// - single: `release_manifest.json` and `<databaseFile>.gz` (`data-2026.12.08`).
// - parts: `release_manifest.json` and `<databaseFile>.gz.part1`, `.part2`, ...
//   (`data-2026.12.18-full`), because GitHub keeps each asset under 2 GiB.
//   The parts are checked against `SHA256SUMS.txt` when it is there.
//
// For single and parts, the database is decompressed and its SHA-256
// compared with the manifest's `checksum`. Every download resumes after a
// dropped connection and after a restart (partial `.part` files are kept).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

/// How a release stores its data.
enum ReleaseLayout { packs, single, parts }

/// What [downloadRelease] wrote.
final class DownloadReport {
  DownloadReport(this.layout, this.files);
  final ReleaseLayout layout;

  /// The verified data files in the output directory.
  final List<File> files;
}

/// Downloads the release whose assets are under [base] (for GitHub
/// `https://github.com/<repo>/releases/download/<tag>/`) into [out].
///
/// [packs] and [languages] choose packs of a packs release (all packs when
/// both are empty); dependencies (`dependsOn`) are added. They are ignored
/// for the other layouts. With [force] verified files are downloaded again.
/// Throws [ReleaseDownloadException] on a checksum mismatch or a missing
/// file, and [IOException] when the network fails after the retries.
Future<DownloadReport> downloadRelease({
  required HttpClient client,
  required Uri base,
  required Directory out,
  Set<String> packs = const {},
  Set<String> languages = const {},
  bool force = false,
  void Function(String line) log = _print,
}) async {
  out.createSync(recursive: true);
  Uri asset(String name) => base.resolve(Uri.encodeComponent(name));
  File local(String name) => File('${out.path}${Platform.pathSeparator}$name');

  Future<void> optional(String name) async {
    final bytes = await _getOrNull(client, asset(name));
    if (bytes != null) local(name).writeAsBytesSync(bytes);
  }

  final catalogBytes = await _getOrNull(client, asset('catalog.json'));
  if (catalogBytes != null) {
    final catalogText = utf8.decode(catalogBytes);
    final catalog = switch (PackCatalog.parse(catalogText)) {
      Success(:final value) => value,
      Failure(:final error) =>
        throw ReleaseDownloadException('catalog.json: ${error.message}'),
    };
    local('catalog.json').writeAsStringSync(catalogText);
    await optional('LICENSE-DATA.txt');
    await optional('LICENSES-THIRD-PARTY.txt');
    final chosen = selectPacks(catalog, packs: packs, languages: languages);
    final files = <File>[];
    for (final e in chosen) {
      final target = local(e.file);
      if (!force && await _matches(target, e.size, e.sha256)) {
        log('${e.file}: already downloaded and verified');
        files.add(target);
        continue;
      }
      final part = File('${target.path}.part');
      if (force && part.existsSync()) part.deleteSync();
      await _download(client, asset(e.file), part, log);
      if (!await _matches(part, e.size, e.sha256)) {
        part.deleteSync();
        throw ReleaseDownloadException(
            '${e.file}: size or SHA-256 differs from catalog.json');
      }
      if (target.existsSync()) target.deleteSync();
      part.renameSync(target.path);
      log('${e.file}: verified');
      files.add(target);
    }
    return DownloadReport(ReleaseLayout.packs, files);
  }

  final manifestBytes = await _getOrNull(client, asset('release_manifest.json'));
  if (manifestBytes == null) {
    throw ReleaseDownloadException(
        'neither catalog.json nor release_manifest.json at $base');
  }
  final manifestText = utf8.decode(manifestBytes);
  final manifest = jsonDecode(manifestText) as Map<String, Object?>;
  final dbName = manifest['databaseFile']! as String;
  final checksum = manifest['checksum']! as String;
  local('release_manifest.json').writeAsStringSync(manifestText);
  await optional('LICENSE-DATA.txt');

  final target = local(dbName);
  if (!force && target.existsSync()) {
    log('Checking existing ${target.path} ...');
    if (await _sha256(target) == checksum) {
      log('Already downloaded and verified.');
      return DownloadReport(
          await _exists(client, asset('$dbName.gz'))
              ? ReleaseLayout.single
              : ReleaseLayout.parts,
          [target]);
    }
    log('Checksum differs; downloading again.');
  }

  // The compressed database, in one file or in parts.
  final ReleaseLayout layout;
  final pieces = <File>[];
  if (await _exists(client, asset('$dbName.gz'))) {
    layout = ReleaseLayout.single;
    final gz = local('$dbName.gz.part');
    if (force && gz.existsSync()) gz.deleteSync();
    await _download(client, asset('$dbName.gz'), gz, log);
    pieces.add(gz);
  } else {
    layout = ReleaseLayout.parts;
    final sumsBytes = await _getOrNull(client, asset('SHA256SUMS.txt'));
    final sums = sumsBytes == null
        ? const <String, String>{}
        : parseSha256Sums(utf8.decode(sumsBytes));
    for (var i = 1;; i++) {
      final name = '$dbName.gz.part$i';
      if (!await _exists(client, asset(name))) break;
      final file = local(name);
      final want = sums[name];
      final complete = !force &&
          want != null &&
          file.existsSync() &&
          await _sha256(file) == want;
      if (!complete) {
        final partial = File('${file.path}.download');
        if (force && partial.existsSync()) partial.deleteSync();
        await _download(client, asset(name), partial, log);
        if (want != null && await _sha256(partial) != want) {
          partial.deleteSync();
          throw ReleaseDownloadException(
              '$name: SHA-256 differs from SHA256SUMS.txt');
        }
        if (file.existsSync()) file.deleteSync();
        partial.renameSync(file.path);
      }
      log('$name: ${want == null ? 'downloaded' : 'verified'}');
      pieces.add(file);
    }
    if (pieces.isEmpty) {
      throw ReleaseDownloadException('no $dbName.gz or $dbName.gz.part1 at $base');
    }
  }

  log('Decompressing and verifying ...');
  final part = File('${target.path}.part');
  final sink = part.openWrite();
  final digest = _DigestSink();
  final hash = sha256.startChunkedConversion(digest);
  // The parts are pieces of one gzip stream: decompress their concatenation.
  await for (final chunk in _concat(pieces).transform(gzip.decoder)) {
    hash.add(chunk);
    sink.add(chunk);
  }
  hash.close();
  await sink.close();
  if (digest.value.toString() != checksum) {
    part.deleteSync();
    throw ReleaseDownloadException(
        'checksum mismatch: expected $checksum, got ${digest.value}');
  }
  if (target.existsSync()) target.deleteSync();
  part.renameSync(target.path);
  for (final p in pieces) {
    p.deleteSync();
  }
  log('Verified SHA-256 $checksum');
  return DownloadReport(layout, [target]);
}

/// The packs of [catalog] named in [packs] or of a language in [languages]
/// (every pack when both are empty), with their dependencies, in catalog
/// order. Throws [ReleaseDownloadException] for an unknown pack id.
List<CatalogEntry> selectPacks(PackCatalog catalog,
    {Set<String> packs = const {}, Set<String> languages = const {}}) {
  for (final id in packs) {
    if (catalog.entry(id) == null) {
      throw ReleaseDownloadException('pack $id is not in catalog.json');
    }
  }
  final wanted = <String>{
    for (final e in catalog.packs)
      if ((packs.isEmpty && languages.isEmpty) ||
          packs.contains(e.packId) ||
          languages.contains(e.language.tag))
        e.packId,
  };
  // Dependencies, transitively.
  final queue = [...wanted];
  while (queue.isNotEmpty) {
    for (final d in catalog.entry(queue.removeLast())!.dependsOn) {
      if (wanted.add(d)) queue.add(d);
    }
  }
  return [
    for (final e in catalog.packs)
      if (wanted.contains(e.packId)) e,
  ];
}

/// `<sha256>  <file name>` lines of a `SHA256SUMS.txt`, by file name.
Map<String, String> parseSha256Sums(String text) => {
      for (final line in const LineSplitter().convert(text))
        if (RegExp(r'^([0-9a-f]{64})\s+\*?(.+)$').firstMatch(line.trim())
            case final m?)
          m.group(2)!: m.group(1)!,
    };

/// A missing file, or one whose size or checksum does not match.
final class ReleaseDownloadException implements Exception {
  ReleaseDownloadException(this.message);
  final String message;
  @override
  String toString() => message;
}

void _print(String line) => stdout.writeln(line);

Stream<List<int>> _concat(List<File> files) async* {
  for (final f in files) {
    yield* f.openRead();
  }
}

Future<bool> _matches(File f, int size, String sha) async =>
    f.existsSync() && f.lengthSync() == size && await _sha256(f) == sha;

/// Downloads [url] into [file], resuming with an HTTP Range request when a
/// partial file exists or the connection drops. A connection that delivers
/// nothing for 60 seconds counts as dropped. Gives up after 8 attempts.
Future<void> _download(
    HttpClient client, Uri url, File file, void Function(String) log) async {
  const attempts = 8;
  for (var attempt = 1;; attempt++) {
    final have = file.existsSync() ? file.lengthSync() : 0;
    try {
      final request = await client.getUrl(url);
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
        await response.drain<void>();
        throw ReleaseDownloadException('HTTP ${response.statusCode} for $url');
      }
      final start = resumed ? have : 0;
      final total =
          response.contentLength < 0 ? -1 : start + response.contentLength;
      log(resumed
          ? 'Resuming ${url.pathSegments.last} at ${start ~/ (1024 * 1024)} MB '
              '(attempt $attempt)'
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
            log('  ${received ~/ (1024 * 1024)} MB$pct, '
                '${watch.elapsed.inSeconds} s');
          }
        }
      } finally {
        await sink.close();
      }
      if (total > 0 && received < total) {
        throw HttpException('Connection ended at $received of $total bytes');
      }
      return;
    } on Exception catch (e) {
      if (e is! IOException && e is! TimeoutException) rethrow;
      if (attempt >= attempts) rethrow;
      log('  connection problem ($e); retrying in ${attempt * 3} s');
      await Future<void>.delayed(Duration(seconds: attempt * 3));
    }
  }
}

/// The body of [url], or null for HTTP 404.
Future<List<int>?> _getOrNull(HttpClient client, Uri url) async {
  final response = await (await client.getUrl(url)).close();
  if (response.statusCode == HttpStatus.notFound) {
    await response.drain<void>();
    return null;
  }
  if (response.statusCode != HttpStatus.ok) {
    await response.drain<void>();
    throw ReleaseDownloadException('HTTP ${response.statusCode} for $url');
  }
  final bytes = <int>[];
  await response.forEach(bytes.addAll);
  return bytes;
}

/// Whether [url] exists (HEAD, following GitHub's redirect to its storage).
Future<bool> _exists(HttpClient client, Uri url) async {
  final response = await (await client.headUrl(url)).close();
  await response.drain<void>();
  if (response.statusCode == HttpStatus.notFound) return false;
  if (response.statusCode == HttpStatus.ok) return true;
  throw ReleaseDownloadException('HTTP ${response.statusCode} for $url');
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
