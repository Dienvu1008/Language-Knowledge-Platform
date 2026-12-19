@Timeout(Duration(minutes: 10))
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';

/// Media packs (media task 3.2, design M5, M6).
void main() {
  late Directory tmp;
  late List<File> dictionaryPacks;
  final en = LanguageCode('en');
  const lexemes = [Sample.lookLexeme, Sample.lookUpLexeme, Sample.houseLexeme];

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_media_pack_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers));
    dictionaryPacks = [for (final p in split.packs) p.file];
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  MediaPackArtwork art(String id, {String type = 'image/svg+xml'}) =>
      MediaPackArtwork(
          mediaAssetId: id,
          mediaType: type,
          bytes: Uint8List.fromList('<svg>$id</svg>'.codeUnits),
          licenseId: 'Apache-2.0',
          credit: 'Noto Emoji by Google, Apache License 2.0',
          sourceReference: 'https://github.com/googlefonts/noto-emoji');

  test('a media pack opens with its core pack; without it, it is refused',
      () async {
    final pack = await writeMediaPack(
        directory: Directory('${tmp.path}/m0'),
        language: en,
        version: 'p1',
        sourceRelease: 's1',
        artworks: [art('noto-emoji:1f3e0'), art('noto-emoji:unused')],
        links: [
          MediaPackLink(
              lexemeId: Sample.houseLexeme, mediaAssetId: 'noto-emoji:1f3e0'),
        ]);
    expect(pack.info.packId, 'en-media');
    expect(pack.info.tier, PackTier.media);
    expect(pack.info.dependsOn, ['en-core']);
    expect(pack.info.formatVersion, KnowledgeDatabase.mediaPackFormatVersion);
    // Artwork no link uses is not written.
    expect((pack.manifest['counts']! as Map)['mediaAsset'], 1);
    final set = (await KnowledgePackSet.open([...dictionaryPacks, pack.file]))
        .valueOrNull!;
    try {
      expect(set.hasMedia(en), isTrue);
      expect(set.hasMedia(LanguageCode('vi')), isFalse);
      expect(set.hasAudio(en), isFalse);
      final pictures = await set.illustrations(StableId(Sample.houseLexeme));
      expect(pictures.single.mediaType, 'image/svg+xml');
      expect(String.fromCharCodes(pictures.single.bytes),
          '<svg>noto-emoji:1f3e0</svg>');
      expect(pictures.single.licenseId, 'Apache-2.0');
      expect(await set.illustrations(StableId(Sample.lookLexeme)), isEmpty);
      expect((await set.lexemes.getById(StableId(Sample.houseLexeme)))?.lemma,
          'house');
    } finally {
      await set.close();
    }
    expect((await KnowledgePackSet.open([pack.file])).isFailure, isTrue);
  });

  test('links to unknown artwork and duplicate links are refused', () async {
    final dir = Directory('${tmp.path}/m1');
    expect(
        () => writeMediaPack(
            directory: dir,
            language: en,
            version: 'p1',
            sourceRelease: 's1',
            artworks: [art('a')],
            links: [MediaPackLink(lexemeId: 'x', mediaAssetId: 'b')]),
        throwsArgumentError);
    expect(
        () => writeMediaPack(
            directory: dir,
            language: en,
            version: 'p1',
            sourceRelease: 's1',
            artworks: [art('a')],
            links: [
              MediaPackLink(lexemeId: 'x', mediaAssetId: 'a'),
              MediaPackLink(lexemeId: 'x', mediaAssetId: 'a', rank: 1),
            ]),
        throwsArgumentError);
  });

  // Feature: media, Property ME2: Pack round trip
  // **Validates: Requirements 1.1, 3.1, 3.2, 4.1**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'pictures read back with their bytes, media types, credits and order, '
      'every asset has a license, credit and source, the checksum verifies '
      'and the file is deterministic', (seed) async {
    final rnd = Random(seed);
    final artworks = <MediaPackArtwork>[
      for (var i = 0, n = 1 + rnd.nextInt(6); i < n; i++)
        MediaPackArtwork(
          mediaAssetId: 'noto-emoji:${i}_${rnd.nextInt(1000)}',
          mediaType: ['image/svg+xml', 'video/lottie+json'][rnd.nextInt(2)],
          bytes: Uint8List.fromList([
            for (var b = 0, len = 1 + rnd.nextInt(64); b < len; b++)
              rnd.nextInt(256)
          ]),
          licenseId: ['Apache-2.0', 'PD'][rnd.nextInt(2)],
          credit: 'Artist $i',
          sourceReference: 'https://example.org/$i',
        ),
    ];
    final links = <MediaPackLink>[];
    for (final lexeme in lexemes) {
      final chosen = [...artworks]..shuffle(rnd);
      for (final (rank, a) in chosen.take(rnd.nextInt(4)).indexed) {
        links.add(MediaPackLink(
            lexemeId: lexeme, mediaAssetId: a.mediaAssetId, rank: rank));
      }
    }
    final dir = Directory('${tmp.path}/r$seed');
    final a = await writeMediaPack(
        directory: Directory('${dir.path}/a'),
        language: en,
        version: 'p1',
        sourceRelease: 's1',
        artworks: artworks,
        links: links);
    final b = await writeMediaPack(
        directory: Directory('${dir.path}/b'),
        language: en,
        version: 'p1',
        sourceRelease: 's1',
        artworks: artworks.reversed.toList(),
        links: links.reversed.toList());
    expect(b.file.readAsBytesSync(), a.file.readAsBytesSync());
    expect(a.manifest['sha256'],
        sha256.convert(a.file.readAsBytesSync()).toString());
    expect((a.manifest['counts']! as Map)['illustration'], links.length);

    final byId = {for (final x in artworks) x.mediaAssetId: x};
    final set = (await KnowledgePackSet.open([...dictionaryPacks, a.file]))
        .valueOrNull!;
    try {
      for (final lexeme in lexemes) {
        final expected = [
          for (final l in links)
            if (l.lexemeId == lexeme) l,
        ]..sort((x, y) => x.rank.compareTo(y.rank));
        final got = await set.illustrations(StableId(lexeme));
        expect([for (final g in got) g.mediaAssetId],
            [for (final l in expected) l.mediaAssetId]);
        for (final g in got) {
          final src = byId[g.mediaAssetId]!;
          expect(g.bytes, src.bytes);
          expect(g.mediaType, src.mediaType);
          expect(g.licenseId, src.licenseId);
          expect(g.credit, src.credit);
          expect(g.sourceReference, src.sourceReference);
          expect(g.licenseId.isNotEmpty && g.credit.isNotEmpty, isTrue);
        }
      }
    } finally {
      await set.close();
      dir.deleteSync(recursive: true);
    }
  });
}
