import 'dart:convert';
import 'dart:io';

import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';

/// Commons license and author per recording (pm-2-audio task 3.1, D6).
String _answer(Map<String, (String license, String artist)> files,
        {List<String> missing = const [], Map<String, String> normalized = const {}}) =>
    jsonEncode({
      'batchcomplete': true,
      'query': {
        'normalized': [
          for (final e in normalized.entries) {'from': e.key, 'to': e.value},
        ],
        'pages': [
          for (final e in files.entries)
            {
              'title': 'File:${e.key}',
              'imageinfo': [
                {
                  'size': 19214,
                  'duration': 1.6,
                  'extmetadata': {
                    'LicenseShortName': {'value': e.value.$1},
                    'Artist': {'value': e.value.$2},
                  },
                },
              ],
            },
          for (final m in missing) {'title': 'File:$m', 'missing': true},
        ],
      },
    });

void main() {
  test('license identifiers of allowed Commons licenses', () {
    expect(allowedCommonsLicense('Public domain'), 'PD');
    expect(allowedCommonsLicense('CC0'), 'CC0-1.0');
    expect(allowedCommonsLicense('CC BY-SA 4.0'), 'CC-BY-SA-4.0');
    expect(allowedCommonsLicense('CC BY-SA 3.0 us'), 'CC-BY-SA-3.0-US');
    expect(allowedCommonsLicense('CC BY 2.0 fr'), 'CC-BY-2.0-FR');
    expect(allowedCommonsLicense('CC BY 4.0'), 'CC-BY-4.0');
    for (final no in [
      'CC BY-NC 4.0', 'CC BY-NC-SA 3.0', 'CC BY-ND 4.0', 'GFDL',
      'Art Libre', '', 'Copyrighted free use',
    ]) {
      expect(allowedCommonsLicense(no), isNull, reason: no);
    }
  });

  test('answers are parsed, normalized titles mapped back, HTML stripped',
      () {
    final infos = parseImageInfo(
        _answer({
          'En-us house.ogg': ('CC BY-SA 4.0',
              '<a href="//commons.wikimedia.org/wiki/User:X">X &amp; Y</a>'),
        }, missing: [
          'Gone.ogg'
        ], normalized: {
          'File:En-us_house.ogg': 'File:En-us house.ogg',
        }),
        ['En-us_house.ogg', 'Gone.ogg', 'Unasked.ogg']);
    expect(infos.map((i) => i.file),
        ['En-us_house.ogg', 'Gone.ogg', 'Unasked.ogg']);
    expect(infos[0].licenseId, 'CC-BY-SA-4.0');
    expect(infos[0].author, 'X & Y');
    expect(infos[0].credit, 'X & Y, CC BY-SA 4.0, via Wikimedia Commons');
    expect(infos[0].size, 19214);
    expect(infos[1].missing, isTrue);
    expect(infos[2].missing, isTrue);
    expect(infos[1].licenseId, isNull);
  });

  test('batches of 50, cached, so a second run asks nothing', () async {
    final dir = Directory.systemTemp.createTempSync('lkp_commons_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final files = [for (var i = 0; i < 120; i++) 'F$i.ogg'];
    final uris = <Uri>[];
    Future<String> fetch(Uri uri) async {
      uris.add(uri);
      final titles = uri.queryParameters['titles']!.split('|');
      return _answer({
        for (final t in titles) t.substring(5): ('CC0', 'A'),
      });
    }

    final cache = File('${dir.path}/commons.jsonl');
    final a = CommonsMetadata(fetch: fetch, cacheFile: cache, pause: Duration.zero);
    final first = await a.infoFor(files);
    expect(first.map((i) => i.file), files);
    expect(uris, hasLength(3));
    expect(uris.first.queryParameters['titles']!.split('|'), hasLength(50));
    final b = CommonsMetadata(fetch: fetch, cacheFile: cache, pause: Duration.zero);
    expect((await b.infoFor(files.reversed.toList())).first.file, 'F119.ogg');
    expect(b.requests, 0);
    expect(uris, hasLength(3));
  });

  // Feature: pm-2-audio, Property AU1: License gate
  // **Validates: Requirements 1.2, 1.4**
  const parts = ['CC', 'BY', 'SA', 'NC', 'ND', '4.0', '3.0', '2.0', 'fr', 'us',
    'Public domain', 'CC0', 'GFDL', '-', ' '];
  Glados(any.list(any.intInRange(0, parts.length)), ExploreConfig(numRuns: 300))
      .test('only public domain, CC0, CC BY and CC BY-SA pass, and a passed '
          'file always has a license id and a credit', (picks) {
    final name = [for (final i in picks) parts[i]].join(' ').trim();
    final id = allowedCommonsLicense(name);
    final upper = name.toUpperCase();
    if (upper.contains('NC') || upper.contains('ND') || upper.contains('GFDL')) {
      expect(id, isNull, reason: name);
    }
    if (id != null) {
      expect(['PD', 'CC0-1.0'].contains(id) || id.startsWith('CC-BY-'),
          isTrue, reason: '$name -> $id');
      final info = CommonsFileInfo(file: 'x.ogg', licenseShortName: name, author: '');
      expect(info.credit, contains(name));
      expect(info.credit, isNotEmpty);
    }
  });
}
