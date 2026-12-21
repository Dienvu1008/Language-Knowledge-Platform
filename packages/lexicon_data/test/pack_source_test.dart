@Timeout(Duration(minutes: 10))
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart';

/// The sources inside packs (release-readiness task 2.2, 2.3, R2, R3).
void main() {
  late Directory tmp;
  late SplitResult split;
  final en = LanguageCode('en');

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_pack_source_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers,
        sources: {
          'en': [
            {
              'kind': 'wordfreq',
              'files': ['large_en.msgpack.gz'],
              'license': 'CC-BY-SA-4.0',
              'attribution': 'wordfreq by Robyn Speer '
                  '(https://github.com/rspeer/wordfreq).',
            },
          ],
        }));
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('the splitter writes the content and selection sources into packs',
      () async {
    final enCore = split.packs.firstWhere((p) => p.info.packId == 'en-core');
    final db = sqlite3.open(enCore.file.path, mode: OpenMode.readOnly);
    try {
      final sources = await readPackSources(sqliteRows(db));
      expect(sources, isNotEmpty);
      expect(sources.where((s) => s.kind == 'content'), isNotEmpty);
      final wf = sources.singleWhere((s) => s.name == 'wordfreq');
      expect(wf.kind, 'selection');
      expect(wf.sourceUrl, 'https://github.com/rspeer/wordfreq');
      expect(wf.licenseUrl, 'https://creativecommons.org/licenses/by-sa/4.0/');
      // What the table holds is what the full scan finds.
      final content = await contentSources(sqliteRows(db));
      expect([for (final s in sources) if (s.kind == 'content') s.key],
          unorderedEquals([for (final s in content) s.key]));
    } finally {
      db.close();
    }
  });

  test('audio and media packs list their licenses; the SDK merges them',
      () async {
    final audio = await writeAudioPack(
        directory: Directory('${tmp.path}/a'),
        language: en,
        version: 'p1',
        sourceRelease: 's1',
        clips: [
          for (final (i, l) in ['CC0-1.0', 'CC-BY-SA-4.0'].indexed)
            AudioPackClip(
                mediaAssetId: 'm$i',
                lexemeId: Sample.houseLexeme,
                bytes: Uint8List.fromList([1]),
                licenseId: l,
                credit: 'Speaker $i',
                sourceReference: 'https://commons.wikimedia.org/'),
        ]);
    final media = await writeMediaPack(
        directory: Directory('${tmp.path}/m'),
        language: en,
        version: 'p1',
        sourceRelease: 's1',
        artworks: [
          MediaPackArtwork(
              mediaAssetId: 'noto-emoji:1f3e0',
              mediaType: 'image/svg+xml',
              bytes: Uint8List.fromList('<svg/>'.codeUnits),
              licenseId: 'Apache-2.0',
              credit: 'Noto Emoji',
              sourceReference: 'https://github.com/googlefonts/noto-emoji'),
        ],
        links: [
          MediaPackLink(
              lexemeId: Sample.houseLexeme, mediaAssetId: 'noto-emoji:1f3e0'),
        ],
        sources: [
          {
            'kind': 'media',
            'files': ['Noto Emoji v1'],
            'license': ['Apache-2.0'],
            'attribution': 'Noto Emoji by Google, Apache License 2.0',
          },
        ]);
    final set = (await KnowledgePackSet.open(
            [for (final p in split.packs) p.file, audio.file, media.file]))
        .valueOrNull!;
    try {
      final all = await set.dataSources();
      final audioSources = [for (final s in all) if (s.kind == 'audio') s];
      expect([for (final s in audioSources) s.licenseId],
          ['CC-BY-SA-4.0', 'CC0-1.0']);
      expect(audioSources.first.packIds, ['en-audio']);
      final noto = all.singleWhere((s) => s.kind == 'media');
      expect((noto.name, noto.version), ('Noto Emoji', 'v1'));
      final wf = all.singleWhere((s) => s.name == 'wordfreq');
      expect(wf.packIds, ['en-core', 'en-ext']);
      expect({for (final s in all) s.key}.length, all.length);
    } finally {
      await set.close();
    }
  });

  test('manifest entries: one source per license, names per kind', () {
    final s = manifestSources([
      {
        'kind': 'curated',
        'files': ['NGSL_1.2.csv'],
        'license': 'CC-BY-SA-4.0',
        'attribution': 'New General Service List (NGSL) by Browne, C. '
            '(https://www.newgeneralservicelist.com), CC BY-SA 4.0.',
      },
      {
        'kind': 'audio',
        'files': ['Wikimedia Commons'],
        'license': ['CC0-1.0', 'PD'],
        'attribution': 'Recordings',
      },
      {
        'kind': 'annotations',
        'files': ['CLDR 49.0.0', 'emoji-test.txt 18.0'],
        'license': ['Unicode-3.0'],
        'attribution': 'Emoji names from the Unicode CLDR Project.',
      },
      'not a map',
    ]);
    expect([for (final x in s) (x.name, x.kind, x.licenseId)], [
      ('New General Service List (NGSL)', 'selection', 'CC-BY-SA-4.0'),
      ('Wikimedia Commons', 'audio', 'CC0-1.0'),
      ('Wikimedia Commons', 'audio', 'PD'),
      ('Unicode CLDR', 'annotations', 'Unicode-3.0'),
    ]);
    expect(s.first.sourceUrl, 'https://www.newgeneralservicelist.com');
    expect(s[2].licenseUrl, '');
  });

  // Feature: release-readiness, Property RR1: Merged sources
  // **Validates: Requirements 1.2, 1.3**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'merged sources hold every source of every pack once, with exactly the '
      'packs that list it, in a stable order', (seed) {
    final rnd = Random(seed);
    const names = ['Tatoeba', 'wordfreq', 'Wiktionary', 'Noto Emoji'];
    const kinds = ['content', 'selection', 'media'];
    const licenses = ['CC-BY-SA-4.0', 'CC0-1.0', 'Apache-2.0'];
    final byPack = <String, List<DataSource>>{
      for (var p = 0, n = rnd.nextInt(5); p < n; p++)
        'pack$p': [
          for (var i = 0, m = rnd.nextInt(6); i < m; i++)
            DataSource(
              name: names[rnd.nextInt(names.length)],
              version: 'v${rnd.nextInt(2)}',
              kind: kinds[rnd.nextInt(kinds.length)],
              licenseId: licenses[rnd.nextInt(licenses.length)],
              attribution: 'credit $p.$i',
            ),
        ],
    };
    final merged = mergeDataSources(byPack);
    final expected = <String, Set<String>>{};
    for (final MapEntry(key: pack, value: list) in byPack.entries) {
      for (final s in list) {
        (expected[s.key] ??= {}).add(pack);
      }
    }
    expect({for (final s in merged) s.key}.length, merged.length);
    expect({for (final s in merged) s.key}, expected.keys.toSet());
    for (final s in merged) {
      expect(s.packIds, expected[s.key]!.toList()..sort());
    }
    final reversed = mergeDataSources(
        {for (final k in byPack.keys.toList().reversed) k: byPack[k]!});
    expect([for (final s in reversed) s.key], [for (final s in merged) s.key]);
  });
}
