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

void main() {
  late Directory tmp;
  late List<File> dictionaryPacks;
  final en = LanguageCode('en');
  const lexemes = [Sample.lookLexeme, Sample.lookUpLexeme, Sample.houseLexeme];

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_audio_pack_');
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

  test('an audio pack opens with its core pack; without it, it is refused',
      () async {
    final pack = await writeAudioPack(
        directory: Directory('${tmp.path}/a0'),
        language: en,
        version: 'p1',
        sourceRelease: 's1',
        clips: [
          AudioPackClip(
              mediaAssetId: 'm1',
              lexemeId: Sample.houseLexeme,
              bytes: Uint8List.fromList([1, 2, 3]),
              licenseId: 'CC-BY-SA-4.0',
              credit: 'A, CC BY-SA 4.0, via Wikimedia Commons',
              sourceReference: 'https://commons.wikimedia.org/wiki/File:A.ogg',
              region: 'US'),
        ]);
    expect(pack.info.packId, 'en-audio');
    expect(pack.info.dependsOn, ['en-core']);
    expect(pack.info.formatVersion, 6);
    final set = (await KnowledgePackSet.open([...dictionaryPacks, pack.file]))
        .valueOrNull!;
    try {
      expect(set.hasAudio(en), isTrue);
      expect(set.hasAudio(LanguageCode('vi')), isFalse);
      final clips = await set.audioClips(StableId(Sample.houseLexeme));
      expect(clips.single.region, 'US');
      expect(clips.single.bytes, [1, 2, 3]);
      expect(await set.audioClips(StableId(Sample.lookLexeme)), isEmpty);
      // The dictionary reads are unchanged by the audio pack.
      expect((await set.lexemes.getById(StableId(Sample.houseLexeme)))?.lemma,
          'house');
    } finally {
      await set.close();
    }
    final alone = await KnowledgePackSet.open([pack.file]);
    expect(alone.isFailure, isTrue);
  });

  // Feature: pm-2-audio, Property AU2: Pack round trip
  // **Validates: Requirements 1.4, 2.1, 2.2, 3.1**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'clips read back with their bytes, region, credit and order, the '
      'manifest checksum verifies, and the file is deterministic', (seed) async {
    final rnd = Random(seed);
    final clips = <AudioPackClip>[];
    for (var i = 0, n = rnd.nextInt(12); i < n; i++) {
      clips.add(AudioPackClip(
        mediaAssetId: 'm${i}_${rnd.nextInt(1000)}',
        lexemeId: lexemes[rnd.nextInt(lexemes.length)],
        bytes: Uint8List.fromList(
            [for (var b = 0, len = 1 + rnd.nextInt(64); b < len; b++) rnd.nextInt(256)]),
        licenseId: ['CC0-1.0', 'CC-BY-SA-4.0', 'PD'][rnd.nextInt(3)],
        credit: 'Speaker $i, via Wikimedia Commons',
        sourceReference: 'https://commons.wikimedia.org/wiki/File:F$i.ogg',
        region: ['US', 'UK', '', null][rnd.nextInt(4)],
        durationMs: rnd.nextBool() ? rnd.nextInt(5000) : null,
        rank: rnd.nextInt(3),
      ));
    }
    final dir = Directory('${tmp.path}/r$seed');
    final a = await writeAudioPack(
        directory: Directory('${dir.path}/a'),
        language: en,
        version: 'p1',
        sourceRelease: 's1',
        clips: clips);
    final b = await writeAudioPack(
        directory: Directory('${dir.path}/b'),
        language: en,
        version: 'p1',
        sourceRelease: 's1',
        clips: clips.reversed.toList());
    expect(b.file.readAsBytesSync(), a.file.readAsBytesSync());
    expect(a.manifest['sha256'], sha256.convert(a.file.readAsBytesSync()).toString());
    expect((a.manifest['counts']! as Map)['audioClip'], clips.length);

    final set = (await KnowledgePackSet.open([...dictionaryPacks, a.file]))
        .valueOrNull!;
    try {
      for (final lexeme in lexemes) {
        final expected = [
          for (final c in clips)
            if (c.lexemeId == lexeme) c,
        ]..sort((x, y) {
            final r = x.rank.compareTo(y.rank);
            return r != 0 ? r : x.mediaAssetId.compareTo(y.mediaAssetId);
          });
        final got = await set.audioClips(StableId(lexeme));
        expect([for (final c in got) c.mediaAssetId],
            [for (final c in expected) c.mediaAssetId]);
        for (var i = 0; i < got.length; i++) {
          expect(got[i].bytes, expected[i].bytes);
          expect(got[i].region,
              (expected[i].region?.isEmpty ?? true) ? null : expected[i].region);
          expect(got[i].credit, expected[i].credit);
          expect(got[i].licenseId, expected[i].licenseId);
          expect(got[i].durationMs, expected[i].durationMs);
          expect(got[i].mimeType, 'audio/mpeg');
        }
      }
    } finally {
      await set.close();
      dir.deleteSync(recursive: true);
    }
  });
}
