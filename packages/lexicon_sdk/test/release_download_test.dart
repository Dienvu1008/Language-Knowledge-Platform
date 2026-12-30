// example/src/release_download.dart against a local HTTP server that serves
// the three release layouts (packs, one .gz file, .gz parts) with HEAD,
// Range and 404, as GitHub's release downloads do.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:test/test.dart';

import '../example/src/release_download.dart';

final class _Server {
  _Server._(this._server);
  final HttpServer _server;
  final files = <String, List<int>>{};
  final requests = <String>[];

  static Future<_Server> start() async {
    final s = _Server._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    s._server.listen(s._handle);
    return s;
  }

  Uri base(String tag) => Uri.parse('http://127.0.0.1:${_server.port}/$tag/');

  Future<void> _handle(HttpRequest r) async {
    final name = Uri.decodeComponent(r.uri.pathSegments.last);
    requests.add('${r.method} $name ${r.headers.value('range') ?? ''}'.trim());
    final body = files[r.uri.pathSegments.map(Uri.decodeComponent).join('/')];
    if (body == null) {
      r.response.statusCode = HttpStatus.notFound;
      await r.response.close();
      return;
    }
    var start = 0;
    final range = r.headers.value(HttpHeaders.rangeHeader);
    if (range != null) {
      start = int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!);
      if (start >= body.length) {
        r.response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        await r.response.close();
        return;
      }
      r.response.statusCode = HttpStatus.partialContent;
    }
    r.response.contentLength = body.length - start;
    if (r.method != 'HEAD') r.response.add(body.sublist(start));
    await r.response.close();
  }

  Future<void> close() => _server.close(force: true);
}

String _sha(List<int> b) => sha256.convert(b).toString();

void main() {
  late Directory tmp;
  late _Server server;
  late HttpClient client;
  late SplitResult split;
  final logs = <String>[];

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('release_download_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers));
    server = await _Server.start();
    client = HttpClient();

    // Packs release.
    for (final p in split.packs) {
      server.files['packs/${p.file.uri.pathSegments.last}'] =
          p.file.readAsBytesSync();
    }
    server.files['packs/catalog.json'] = split.catalogFile!.readAsBytesSync();
    server.files['packs/LICENSE-DATA.txt'] = utf8.encode('CC BY-SA 4.0');

    // Single and parts releases of the same database.
    final db = release.readAsBytesSync();
    final gz = gzip.encode(db);
    final manifest = utf8.encode(jsonEncode(
        {'databaseFile': 'knowledge_x.sqlite', 'checksum': _sha(db)}));
    server.files['single/release_manifest.json'] = manifest;
    server.files['single/knowledge_x.sqlite.gz'] = gz;
    server.files['parts/release_manifest.json'] = manifest;
    final size = (gz.length / 3).ceil();
    final sums = StringBuffer();
    for (var i = 0; i * size < gz.length; i++) {
      final end = (i + 1) * size < gz.length ? (i + 1) * size : gz.length;
      final piece = gz.sublist(i * size, end);
      server.files['parts/knowledge_x.sqlite.gz.part${i + 1}'] = piece;
      sums.writeln('${_sha(piece)}  knowledge_x.sqlite.gz.part${i + 1}');
    }
    server.files['parts/SHA256SUMS.txt'] = utf8.encode(sums.toString());
  });
  tearDownAll(() async {
    client.close(force: true);
    await server.close();
    tmp.deleteSync(recursive: true);
  });
  setUp(() {
    logs.clear();
    server.requests.clear();
  });

  Future<DownloadReport> download(String tag, Directory out,
          {Set<String> packs = const {}, Set<String> languages = const {}}) =>
      downloadRelease(
          client: client,
          base: server.base(tag),
          out: out,
          packs: packs,
          languages: languages,
          log: logs.add);

  test('packs: a language and its dependencies, checked, then skipped',
      () async {
    final out = Directory('${tmp.path}/out_packs');
    final catalog = PackCatalog.parse(
            utf8.decode(server.files['packs/catalog.json']!))
        .valueOrNull!;
    final ext = catalog.packs.firstWhere((e) => e.dependsOn.isNotEmpty);
    final r = await download('packs', out, packs: {ext.packId});
    expect(r.layout, ReleaseLayout.packs);
    expect({for (final f in r.files) f.uri.pathSegments.last},
        {ext.file, for (final d in ext.dependsOn) catalog.entry(d)!.file});
    for (final f in r.files) {
      final e = catalog.packs.firstWhere((e) => e.file == f.uri.pathSegments.last);
      expect(_sha(f.readAsBytesSync()), e.sha256);
    }
    expect(File('${out.path}/catalog.json').existsSync(), isTrue);
    expect(File('${out.path}/LICENSE-DATA.txt').readAsStringSync(),
        'CC BY-SA 4.0');

    // A second run downloads no pack again.
    server.requests.clear();
    await download('packs', out, packs: {ext.packId});
    expect(server.requests.where((q) => q.contains('.sqlite')), isEmpty);
    expect(logs.where((l) => l.contains('already downloaded')),
        hasLength(r.files.length));

    // By language: every pack of it.
    final lang = ext.language.tag;
    final byLang = await download('packs', Directory('${tmp.path}/out_lang'),
        languages: {lang});
    expect(byLang.files.length,
        catalog.packs.where((e) => e.language.tag == lang).length);
  });

  test('packs: an unknown pack id or a damaged file is an error', () async {
    expect(() => download('packs', Directory('${tmp.path}/out_bad'),
            packs: {'xx-core'}),
        throwsA(isA<ReleaseDownloadException>()));

    final catalog = PackCatalog.parse(
            utf8.decode(server.files['packs/catalog.json']!))
        .valueOrNull!;
    final core = catalog.packs.firstWhere((e) => e.dependsOn.isEmpty);
    final key = 'packs/${core.file}';
    final good = server.files[key]!;
    server.files[key] = Uint8List.fromList([...good]..[100] ^= 0xff);
    try {
      final out = Directory('${tmp.path}/out_damaged');
      await expectLater(download('packs', out, packs: {core.packId}),
          throwsA(isA<ReleaseDownloadException>()));
      expect(File('${out.path}/${core.file}').existsSync(), isFalse);
      expect(File('${out.path}/${core.file}.part').existsSync(), isFalse);
    } finally {
      server.files[key] = good;
    }
  });

  test('single: one .gz file, checked against the manifest', () async {
    final out = Directory('${tmp.path}/out_single');
    final r = await download('single', out);
    expect(r.layout, ReleaseLayout.single);
    expect(_sha(r.files.single.readAsBytesSync()),
        jsonDecode(utf8.decode(server.files['single/release_manifest.json']!))[
            'checksum']);
    expect(out.listSync().map((e) => e.uri.pathSegments.last),
        isNot(contains('knowledge_x.sqlite.gz.part')));
  });

  test('parts: joined, checked and decompressed; resumes a partial part',
      () async {
    final out = Directory('${tmp.path}/out_parts')..createSync();
    // A first attempt that stopped after half of part 2.
    final p2 = server.files['parts/knowledge_x.sqlite.gz.part2']!;
    File('${out.path}/knowledge_x.sqlite.gz.part1').writeAsBytesSync(
        server.files['parts/knowledge_x.sqlite.gz.part1']!);
    File('${out.path}/knowledge_x.sqlite.gz.part2.download')
        .writeAsBytesSync(p2.sublist(0, p2.length ~/ 2));

    final r = await download('parts', out);
    expect(r.layout, ReleaseLayout.parts);
    expect(_sha(r.files.single.readAsBytesSync()),
        jsonDecode(utf8.decode(server.files['parts/release_manifest.json']!))[
            'checksum']);
    // Part 1 was complete and part 2 resumed with a Range request.
    expect(server.requests,
        isNot(contains('GET knowledge_x.sqlite.gz.part1')));
    expect(server.requests,
        contains('GET knowledge_x.sqlite.gz.part2 bytes=${p2.length ~/ 2}-'));
    // The parts are removed once the database is verified.
    expect(out.listSync().where((e) => e.path.contains('.part')), isEmpty);
  });

  test('a release without a manifest or catalog is an error', () async {
    await expectLater(download('none', Directory('${tmp.path}/out_none')),
        throwsA(isA<ReleaseDownloadException>()));
  });

  test('SHA256SUMS lines', () {
    expect(
        parseSha256Sums('${'a' * 64}  x.gz.part1\n${'b' * 64} *y\n\nbad line'),
        {'x.gz.part1': 'a' * 64, 'y': 'b' * 64});
  });
}
