import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

/// Audio pack build (pm-2-audio tasks 2.2, 3.2, 3.3) with fake Commons,
/// downloads and encoder.
AudioRow _r(String lexeme, String lemma, String file,
        {String region = '', int rank = 0}) =>
    (lexemeId: lexeme, lemma: lemma, file: file, region: region, rank: rank);

void main() {
  test('shared files are dropped, at most 3 per region, ranks renumbered',
      () {
    final rows = [
      _r('l1', 'house', 'h1.ogg', region: 'US', rank: 0),
      _r('l1', 'house', 'tone.ogg', rank: 1),
      _r('l1', 'house', 'h2.ogg', region: 'US', rank: 2),
      _r('l1', 'house', 'h3.ogg', region: 'US', rank: 3),
      _r('l1', 'house', 'h4.ogg', region: 'US', rank: 4),
      _r('l1', 'house', 'h5.ogg', region: 'UK', rank: 5),
      _r('l2', 'a', 'tone.ogg'),
      _r('l3', 'b', 'tone.ogg'),
      _r('l4', 'c', 'tone.ogg'),
      _r('l5', 'not core', 'x.ogg'),
    ];
    final chosen = chooseRecordings(rows, {'l1', 'l2'});
    expect([for (final c in chosen) '${c.lexemeId}:${c.file}:${c.rank}'], [
      'l1:h1.ogg:0', 'l1:h2.ogg:1', 'l1:h3.ogg:2', 'l1:h5.ogg:3',
    ]);
  });

  test('a file shared by 3 lemmas is kept, by 4 is not', () {
    final three = [for (final w in ['a', 'b', 'c']) _r('l$w', w, 's.ogg')];
    expect(chooseRecordings(three, {'la'}), hasLength(1));
    expect(chooseRecordings([...three, _r('ld', 'd', 's.ogg')], {'la'}), isEmpty);
  });

  test('MP3 URLs follow the Commons storage layout', () {
    // From the Kaikki dumps (mp3_url of "Vi ngang tone.ogg").
    expect(commonsMp3Url('Vi ngang tone.ogg').toString(),
        'https://upload.wikimedia.org/wikipedia/commons/transcoded/7/7b/'
        'Vi_ngang_tone.ogg/Vi_ngang_tone.ogg.mp3');
    expect(commonsMp3Url('De-frei.ogg').toString(),
        'https://upload.wikimedia.org/wikipedia/commons/transcoded/6/66/'
        'De-frei.ogg/De-frei.ogg.mp3');
    expect(commonsMp3Url('x.mp3').path, isNot(contains('transcoded')));
  });

  test('MP3 URLs use the normalized title: first letter upper-cased', () {
    // Commons API: en-us-kneel.ogg -> En-us-kneel.ogg under 7/72,
    // zh-xī.ogg -> Zh-xī.ogg under 8/8f.
    expect(commonsMp3Url('en-us-kneel.ogg').toString(),
        'https://upload.wikimedia.org/wikipedia/commons/transcoded/7/72/'
        'En-us-kneel.ogg/En-us-kneel.ogg.mp3');
    expect(commonsMp3Url('zh-x\u012b.ogg').toString(),
        'https://upload.wikimedia.org/wikipedia/commons/transcoded/8/8f/'
        'Zh-x%C4%AB.ogg/Zh-x%C4%AB.ogg.mp3');
    expect(commonsTitle('\u00fcber x.ogg'), '\u00dcber_x.ogg');
    expect(commonsTitle('1-a.ogg'), '1-a.ogg');
  });

  test('MP3 URLs encode parentheses as in the dump', () {
    expect(commonsMp3Url('LL-Q9199 (vie)-Penn Zero MSSJ-y.wav').toString(),
        'https://upload.wikimedia.org/wikipedia/commons/transcoded/c/c6/'
        'LL-Q9199_%28vie%29-Penn_Zero_MSSJ-y.wav/'
        'LL-Q9199_%28vie%29-Penn_Zero_MSSJ-y.wav.mp3');
  });

  test('a missing marker is retried when the URL changes', () async {
    final tmp = Directory.systemTemp.createTempSync('lkp_mp3_marker_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final asked = <Uri>[];
    final d = Mp3Downloads(
        directory: tmp,
        pause: Duration.zero,
        fetch: (u) async {
          asked.add(u);
          return Uint8List.fromList([1, 2, 3]);
        });
    // A marker from an older build, holding the file name, not the URL.
    File('${tmp.path}/mp3/${cacheKey('en-us-kneel.ogg')}.missing')
        .writeAsStringSync('en-us-kneel.ogg');
    expect(await d.get('en-us-kneel.ogg'), isNotNull);
    expect(asked, [commonsMp3Url('en-us-kneel.ogg')]);
    // A marker for the current URL is trusted.
    File('${tmp.path}/mp3/${cacheKey('Gone.ogg')}.missing')
        .writeAsStringSync('${commonsMp3Url('Gone.ogg')}');
    expect(await d.get('Gone.ogg'), isNull);
    expect(asked, hasLength(1));
  });

  test('ffmpeg arguments: mono, 22.05 kHz, 32 kbit/s, no metadata', () {
    final a = ffmpegArgs('in.mp3', 'out.mp3');
    expect(a.join(' '), contains('-ac 1 -ar 22050 -codec:a libmp3lame -b:a 32k'));
    expect(a, containsAll(['-map_metadata', '-1', '+bitexact']));
    expect(a.last, 'out.mp3');
  });

  test('builds a pack from a release, caching every request', () async {
    final tmp = Directory.systemTemp.createTempSync('lkp_audio_build_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    // A small release with recordings in its metadata.
    final dump = File('${tmp.path}/d.jsonl')
      ..writeAsStringSync([
        '{"word":"house","pos":"noun","lang_code":"en","sounds":['
            '{"audio":"En-us-house.ogg","tags":["US"]},'
            '{"audio":"Long.ogg","tags":["US"]},'
            '{"audio":"Nc.ogg","tags":["UK"]},'
            '{"audio":"Gone.ogg","tags":["UK"]}],'
            '"senses":[{"glosses":["A building"]}]}',
        '{"word":"water","pos":"noun","lang_code":"en","sounds":['
            '{"audio":"En-water.ogg"}],"senses":[{"glosses":["A liquid"]}]}',
      ].join('\n'));
    final r = await StreamingImportPipeline(
      licenseManifest: kaikkiLicenseManifest,
      publishConfig: PublishConfig(
          outputDirectory: Directory('${tmp.path}/rel'),
          version: 'v1',
          publishedAt: DateTime.utc(2026, 12, 17)),
      mergeLexemes: true,
    ).run(adapters: [KaikkiAdapter(entryLanguages: {'en'})], configs: {
      kaikkiSourceName: SourceConfig(
          sourceName: kaikkiSourceName,
          datasetVersion: 'd1',
          languageCode: LanguageCode('en'),
          importTimestamp: DateTime.utc(2026, 12, 17),
          inputPath: dump.path),
    });
    final releaseFile = r.published.databaseFile;
    final rel = sqlite3.open(releaseFile.path, mode: OpenMode.readOnly);
    final house = rel
        .select("SELECT stable_id FROM lexeme WHERE lemma = 'house'")
        .single
        .columnAt(0) as String;
    rel.dispose();
    // Only "house" is core.
    final tiers = File('${tmp.path}/tiers.tsv')..writeAsStringSync('$house\tcore\n');
    // Split first, so the audio pack joins a catalog and a core pack.
    final split = await splitRelease(SplitConfig(
        release: releaseFile,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers,
        defaultTier: null));
    expect(split.ok, isTrue);

    final commonsRequests = <Uri>[];
    Future<String> commonsFake(Uri uri) async {
      commonsRequests.add(uri);
      final titles = uri.queryParameters['titles']!.split('|');
      return jsonEncode({
        'query': {
          'pages': [
            for (final t in titles)
              if (t == 'File:Gone.ogg')
                {'title': t, 'missing': true}
              else
                {
                  'title': t,
                  'imageinfo': [
                    {
                      'duration': t == 'File:Long.ogg' ? 1800.0 : 1.2,
                      'extmetadata': {
                        'LicenseShortName': {
                          'value': t == 'File:Nc.ogg' ? 'CC BY-NC 4.0' : 'CC BY-SA 4.0'
                        },
                        'Artist': {'value': 'Speaker'},
                      },
                    },
                  ],
                },
          ],
        },
      });
    }

    final downloadsAsked = <Uri>[];
    Future<Uint8List?> downloadFake(Uri uri) async {
      downloadsAsked.add(uri);
      return Uint8List.fromList(utf8.encode('mp3 of $uri'));
    }

    var encodes = 0;
    Future<Uint8List> encodeFake(File input, File output) async {
      encodes++;
      final b = Uint8List.fromList([...input.readAsBytesSync().take(8), 42]);
      output.writeAsBytesSync(b);
      return b;
    }

    Future<List<AudioPackReport>> build() => buildAudioPacks(
          release: releaseFile,
          metadata: File('${releaseFile.parent.path}/$releaseMetadataFileName'),
          tiers: tiers,
          out: Directory('${tmp.path}/packs'),
          version: 'p1',
          languages: const ['en'],
          commons: CommonsMetadata(
              fetch: commonsFake,
              cacheFile: File('${tmp.path}/cache/commons.jsonl')
                ..parent.createSync(recursive: true),
              pause: Duration.zero),
          downloads: Mp3Downloads(
              directory: Directory('${tmp.path}/cache'),
              fetch: downloadFake,
              pause: Duration.zero),
          encoded: EncodedCache(
              directory: Directory('${tmp.path}/cache'), encoder: encodeFake),
        );

    final report = (await build()).single;
    expect(report.coreLexemes, 1);
    expect(report.chosen, 4);
    expect(report.missingOnCommons, 1);
    expect(report.tooLong, 1);
    expect(report.skippedLicenses, {'CC BY-NC 4.0': 1});
    expect(report.clips, 1);
    expect(downloadsAsked, hasLength(1), reason: 'only the allowed file');
    expect(encodes, 1);

    // A second run is answered from the cache.
    await build();
    expect(commonsRequests, hasLength(1));
    expect(downloadsAsked, hasLength(1));
    expect(encodes, 1);

    // The catalog lists the audio pack, and the Pack_Set reads its clip.
    final catalog = jsonDecode(
        File('${tmp.path}/packs/catalog.json').readAsStringSync()) as Map;
    expect([for (final p in catalog['packs'] as List) (p as Map)['packId']],
        containsAll(['en-core', 'en-audio']));
    final set = (await KnowledgePackSet.open([
      for (final p in split.packs) p.file,
      report.pack!.file,
    ]))
        .valueOrNull!;
    try {
      final clips = await set.audioClips(StableId(house));
      expect(clips.single.credit, 'Speaker, CC BY-SA 4.0, via Wikimedia Commons');
      expect(clips.single.licenseId, 'CC-BY-SA-4.0');
      expect(clips.single.region, 'US');
      expect(clips.single.durationMs, 1200);
      expect(clips.single.sourceReference,
          'https://commons.wikimedia.org/wiki/File:En-us-house.ogg');
    } finally {
      await set.close();
    }
  });
}
