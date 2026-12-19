@Timeout(Duration(minutes: 10))
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:glados/glados.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';

/// Media packs in the SDK (media task 4.1, design M7): pictures by lexeme,
/// and nothing else changes with or without a media pack.
void main() {
  late Directory tmp;
  late List<File> dictionaryPacks;
  late File audioPack;
  late File mediaPack;
  final en = LanguageCode('en');

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('sdk_media_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers));
    dictionaryPacks = [for (final p in split.packs) p.file];
    audioPack = (await writeAudioPack(
      directory: Directory('${tmp.path}/packs'),
      language: en,
      version: 'p1',
      sourceRelease: 's1',
      clips: [
        AudioPackClip(
          mediaAssetId: 'commons:house',
          lexemeId: Sample.houseLexeme,
          bytes: Uint8List.fromList([1, 2, 3]),
          licenseId: 'CC0-1.0',
          credit: 'Speaker, CC0, via Wikimedia Commons',
          sourceReference: 'https://commons.wikimedia.org/wiki/File:H.ogg',
        ),
      ],
    ))
        .file;
    // "house" has two pictures, "look" none.
    mediaPack = (await writeMediaPack(
      directory: Directory('${tmp.path}/packs'),
      language: en,
      version: 'p1',
      sourceRelease: 's1',
      artworks: [
        for (final id in ['1f3e0', '1f3e1'])
          MediaPackArtwork(
            mediaAssetId: 'noto-emoji:$id',
            mediaType: 'image/svg+xml',
            bytes: Uint8List.fromList('<svg>$id</svg>'.codeUnits),
            licenseId: 'Apache-2.0',
            credit: 'Noto Emoji by Google, Apache License 2.0',
            sourceReference: 'https://github.com/googlefonts/noto-emoji',
          ),
      ],
      links: [
        MediaPackLink(
            lexemeId: Sample.houseLexeme,
            mediaAssetId: 'noto-emoji:1f3e1',
            rank: 1),
        MediaPackLink(
            lexemeId: Sample.houseLexeme, mediaAssetId: 'noto-emoji:1f3e0'),
      ],
    ))
        .file;
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  Future<LexiconSdk> open({required bool withMedia}) async {
    final sdk = (await LexiconSdkBuilder().openPacks(packs: [
      ...dictionaryPacks,
      audioPack,
      if (withMedia) mediaPack,
    ]))
        .valueOrNull!;
    addTearDown(sdk.close);
    return sdk;
  }

  test('pictures of a lexeme by rank, with media type and credit', () async {
    final sdk = await open(withMedia: true);
    final pictures =
        (await sdk.knowledge.getIllustrations(StableId(Sample.houseLexeme)))
            .valueOrNull!;
    expect([for (final p in pictures) p.mediaAssetId],
        ['noto-emoji:1f3e0', 'noto-emoji:1f3e1']);
    expect(pictures.first.mediaType, 'image/svg+xml');
    expect(pictures.first.credit, 'Noto Emoji by Google, Apache License 2.0');
    expect(String.fromCharCodes(pictures.first.bytes), '<svg>1f3e0</svg>');
    expect(
        (await sdk.knowledge.getIllustrations(StableId(Sample.lookLexeme)))
            .valueOrNull,
        isEmpty);
    expect(sdk.packs.map((p) => p.packId), contains('en-media'));
  });

  test('without a media pack: no pictures', () async {
    final sdk = await open(withMedia: false);
    expect(
        (await sdk.knowledge.getIllustrations(StableId(Sample.houseLexeme)))
            .valueOrNull,
        isEmpty);
  });

  test('without packs the call reports the capability as unavailable',
      () async {
    final sdk = LexiconSdkBuilder().build();
    addTearDown(sdk.close);
    expect(
        (await sdk.knowledge.getIllustrations(StableId(Sample.houseLexeme)))
            .isFailure,
        isTrue);
  });

  // Feature: media, Property ME3: No effect without the pack
  // **Validates: Requirements 3.4, 4.2**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'search, autocomplete, lexeme reads with their media, senses and '
      'recordings are the same with and without a media pack', (seed) async {
    final rnd = Random(seed);
    const queries = ['house', 'look', 'look up', 'ho', 'nhà', 'xyz', 'l'];
    final q = queries[rnd.nextInt(queries.length)];
    final ids = [Sample.houseLexeme, Sample.lookLexeme, Sample.lookUpLexeme];
    final id = StableId(ids[rnd.nextInt(ids.length)]);
    Future<List<Object?>> observe(LexiconSdk sdk) async {
      final search = (await sdk.search(q)).valueOrNull ?? const [];
      final lexeme = (await sdk.knowledge.getLexeme(id)).valueOrNull;
      return [
        [
          for (final r in search)
            '${r.stableId}|${r.lexemeId}|${r.headword}|${r.score}'
        ],
        (await sdk.autocomplete(q)).valueOrNull,
        lexeme?.lemma,
        [for (final m in lexeme?.media ?? const <MediaAsset>[]) m.id.value],
        [
          for (final s in (await sdk.knowledge.getSenses(id)).valueOrNull ??
              const <WordSense>[])
            '${s.id.value}|${s.media.length}'
        ],
        [
          for (final c in (await sdk.knowledge.getAudioClips(id)).valueOrNull ??
              const <AudioClip>[])
            c.mediaAssetId
        ],
      ];
    }

    final withMedia = await open(withMedia: true);
    final without = await open(withMedia: false);
    expect(await observe(withMedia), await observe(without));
  });
}
