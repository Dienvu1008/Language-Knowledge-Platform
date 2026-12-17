/// Wikimedia Commons metadata of pronunciation recordings (pm-2-audio D6):
/// license, author and size per file, read through the Commons API in
/// batches and cached locally.
library;

import 'dart:convert';
import 'dart:io';

/// Commons and Wikimedia ask API clients to identify themselves.
const commonsUserAgent = 'LanguageKnowledgePlatform-audio/0.1 '
    '(https://github.com/Dienvu1008/Language-Knowledge-Platform; '
    'dienvu1008@gmail.com)';

/// Titles per `prop=imageinfo` request (the API's limit for clients
/// without the apihighlimits right).
const commonsBatchSize = 50;

/// What the build keeps about one Commons file.
final class CommonsFileInfo {
  const CommonsFileInfo({
    required this.file,
    required this.licenseShortName,
    required this.author,
    this.size,
    this.durationSeconds,
    this.missing = false,
  });

  /// File name without the `File:` prefix, as the dictionary names it.
  final String file;

  /// `LicenseShortName` as Commons states it ("CC BY-SA 4.0").
  final String licenseShortName;

  /// The author as plain text (Commons gives HTML).
  final String author;
  final int? size;
  final double? durationSeconds;

  /// The file does not exist on Commons (deleted or renamed).
  final bool missing;

  /// The license identifier used in packs, or null when the license is not
  /// allowed (see [allowedCommonsLicense]).
  String? get licenseId => allowedCommonsLicense(licenseShortName);

  /// The file's page, linked from the credit.
  String get pageUrl =>
      'https://commons.wikimedia.org/wiki/File:${Uri.encodeComponent(file.replaceAll(' ', '_'))}';

  /// "Author, CC BY-SA 4.0, via Wikimedia Commons".
  String get credit =>
      '${author.isEmpty ? 'Unknown author' : author}, $licenseShortName, '
      'via Wikimedia Commons';

  Map<String, Object?> toJson() => {
        'file': file,
        'license': licenseShortName,
        'author': author,
        if (size != null) 'size': size,
        if (durationSeconds != null) 'duration': durationSeconds,
        if (missing) 'missing': true,
      };

  static CommonsFileInfo fromJson(Map<String, Object?> m) => CommonsFileInfo(
        file: m['file'] as String,
        licenseShortName: m['license'] as String? ?? '',
        author: m['author'] as String? ?? '',
        size: (m['size'] as num?)?.toInt(),
        durationSeconds: (m['duration'] as num?)?.toDouble(),
        missing: m['missing'] == true,
      );
}

/// The pack license identifier of a Commons `LicenseShortName`, or null
/// when the app may not use it: public domain, CC0, CC BY and CC BY-SA (any
/// version and port) are allowed; NC, ND and every other license are not
/// (pm-2-audio D6, Requirement 1.2).
String? allowedCommonsLicense(String shortName) {
  final s = shortName.trim();
  final lower = s.toLowerCase();
  if (lower == 'public domain' || lower == 'pd' || lower.startsWith('pd-')) {
    return 'PD';
  }
  if (lower == 'cc0' || lower == 'cc0 1.0' || lower == 'cc-zero') {
    return 'CC0-1.0';
  }
  final m = RegExp(r'^cc[ -]by(-sa)?[ -](\d\.\d)(?:[ -]([a-z]{2,3}))?$')
      .firstMatch(lower);
  if (m == null) return null;
  return [
    'CC-BY${m[1] == null ? '' : '-SA'}',
    m[2]!,
    if (m[3] != null) m[3]!.toUpperCase(),
  ].join('-');
}

/// Strips HTML tags and entities from an `extmetadata` value.
String plainText(String html) => html
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#039;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&nbsp;', ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Reads [CommonsFileInfo] for many files: from [cacheFile] first, the
/// rest from the Commons API in batches of [commonsBatchSize], one request
/// at a time with [pause] between requests (Requirement 1.5). [fetch]
/// performs a GET and returns the body; tests pass a fake.
final class CommonsMetadata {
  CommonsMetadata({
    required this.fetch,
    required this.cacheFile,
    this.pause = const Duration(milliseconds: 500),
  }) {
    if (cacheFile.existsSync()) {
      for (final line in cacheFile.readAsLinesSync()) {
        if (line.trim().isEmpty) continue;
        final info =
            CommonsFileInfo.fromJson(jsonDecode(line) as Map<String, Object?>);
        _cache[info.file] = info;
      }
    }
  }

  final Future<String> Function(Uri uri) fetch;
  final File cacheFile;
  final Duration pause;
  final _cache = <String, CommonsFileInfo>{};

  /// Requests made by this instance (not answered from the cache).
  int requests = 0;

  /// Info for every file in [files], in the same order.
  Future<List<CommonsFileInfo>> infoFor(List<String> files,
      {void Function(int done, int total)? progress}) async {
    final missing = [
      for (final f in {...files})
        if (!_cache.containsKey(f)) f,
    ];
    final sink = cacheFile.openWrite(mode: FileMode.append);
    try {
      for (var i = 0; i < missing.length; i += commonsBatchSize) {
        final batch = missing.sublist(
            i,
            i + commonsBatchSize < missing.length
                ? i + commonsBatchSize
                : missing.length);
        if (requests > 0) await Future<void>.delayed(pause);
        requests++;
        for (final info in parseImageInfo(await fetch(_uri(batch)), batch)) {
          _cache[info.file] = info;
          sink.writeln(jsonEncode(info.toJson()));
        }
        progress?.call(i + batch.length, missing.length);
      }
    } finally {
      await sink.close();
    }
    return [for (final f in files) _cache[f]!];
  }

  static Uri _uri(List<String> files) =>
      Uri.https('commons.wikimedia.org', '/w/api.php', {
        'action': 'query',
        'format': 'json',
        'formatversion': '2',
        'prop': 'imageinfo',
        'iiprop': 'extmetadata|size',
        'iiextmetadatafilter': 'LicenseShortName|Artist',
        'titles': [for (final f in files) 'File:$f'].join('|'),
      });
}

/// Parses a `prop=imageinfo` answer (format version 2) for [requested]
/// files. A file the answer does not mention, or marks missing, is
/// returned with `missing: true`. Commons normalizes titles (underscores,
/// first letter); the `normalized` list maps them back.
List<CommonsFileInfo> parseImageInfo(String body, List<String> requested) {
  final json = jsonDecode(body) as Map<String, Object?>;
  final query = (json['query'] as Map<String, Object?>?) ?? const {};
  final toRequested = <String, String>{
    for (final f in requested) 'File:$f': f,
  };
  for (final n in (query['normalized'] as List?) ?? const []) {
    final m = n as Map<String, Object?>;
    final from = toRequested[m['from']];
    if (from != null) toRequested[m['to'] as String] = from;
  }
  final found = <String, CommonsFileInfo>{};
  for (final p in (query['pages'] as List?) ?? const []) {
    final page = p as Map<String, Object?>;
    final file = toRequested[page['title']];
    if (file == null) continue;
    final info = (page['imageinfo'] as List?)?.firstOrNull
        as Map<String, Object?>?;
    if (page['missing'] == true || info == null) {
      found[file] = CommonsFileInfo(
          file: file, licenseShortName: '', author: '', missing: true);
      continue;
    }
    final meta = (info['extmetadata'] as Map<String, Object?>?) ?? const {};
    String value(String k) =>
        plainText(((meta[k] as Map<String, Object?>?)?['value'] as String?) ?? '');
    found[file] = CommonsFileInfo(
      file: file,
      licenseShortName: value('LicenseShortName'),
      author: value('Artist'),
      size: (info['size'] as num?)?.toInt(),
      durationSeconds: (info['duration'] as num?)?.toDouble(),
    );
  }
  return [
    for (final f in requested)
      found[f] ??
          CommonsFileInfo(
              file: f, licenseShortName: '', author: '', missing: true),
  ];
}

/// A GET with [commonsUserAgent], retried with back-off on server errors
/// and network failures.
Future<String> Function(Uri) commonsFetcher(HttpClient client) {
  client.userAgent = commonsUserAgent;
  return (uri) async {
    for (var attempt = 0;; attempt++) {
      try {
        final res = await (await client.getUrl(uri)).close();
        final body = await res.transform(utf8.decoder).join();
        if (res.statusCode == 200) return body;
        if (res.statusCode < 500 && res.statusCode != 429) {
          throw HttpException('HTTP ${res.statusCode}', uri: uri);
        }
        if (attempt >= 5) {
          throw HttpException('HTTP ${res.statusCode}', uri: uri);
        }
      } on SocketException {
        if (attempt >= 5) rethrow;
      }
      await Future<void>.delayed(Duration(seconds: 5 << attempt));
    }
  };
}
