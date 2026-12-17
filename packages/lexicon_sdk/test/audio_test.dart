@Timeout(Duration(minutes: 10))
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:glados/glados.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';

/// Audio packs in the SDK (pm-2-audio task 4): clips by lexeme, and the
/// recording first in the TTS chain.
final class _Native implements NativeOsTtsProvider {
  final spoken = <String>[];
  @override
  String get name => 'native';
  @override
  bool get isCloud => false;
  @override
  bool get isEnabled => true;
  @override
  Future<bool> canSpeak(String text, LanguageCode language) async => true;
  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    spoken.add(text);
    return const Success(null);
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => [
        Voice(id: 'v', name: 'v', language: language, providerName: name),
      ];
}

void main() {
  late Directory tmp;
  late List<File> dictionaryPacks;
  late File audioPack;
  final en = LanguageCode('en');

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('sdk_audio_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers));
    dictionaryPacks = [for (final p in split.packs) p.file];
    // "house" has two recordings, "look" none.
    audioPack = (await writeAudioPack(
      directory: Directory('${tmp.path}/packs'),
      language: en,
      version: 'p1',
      sourceRelease: 's1',
      clips: [
        for (final (i, region) in ['US', 'UK'].indexed)
          AudioPackClip(
            mediaAssetId: 'commons:house-$region',
            lexemeId: Sample.houseLexeme,
            bytes: Uint8List.fromList([i + 1, 2, 3]),
            licenseId: 'CC-BY-SA-4.0',
            credit: 'Speaker $region, CC BY-SA 4.0, via Wikimedia Commons',
            sourceReference: 'https://commons.wikimedia.org/wiki/File:H$region.ogg',
            region: region,
            rank: i,
          ),
      ],
    ))
        .file;
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  Future<(LexiconSdk, _Native, List<AudioClip>)> open(
      {bool withAudio = true, bool failingPlayer = false}) async {
    final native = _Native();
    final played = <AudioClip>[];
    final sdk = (await (LexiconSdkBuilder()
              ..withTtsProviders(native: native)
              ..withAudioPlayer((clip) async {
                if (failingPlayer) throw StateError('no audio device');
                played.add(clip);
              }))
            .openPacks(packs: [...dictionaryPacks, if (withAudio) audioPack]))
        .valueOrNull!;
    addTearDown(sdk.close);
    return (sdk, native, played);
  }

  test('clips of a lexeme with region, credit and source', () async {
    final (sdk, _, _) = await open();
    final clips =
        (await sdk.knowledge.getAudioClips(StableId(Sample.houseLexeme)))
            .valueOrNull!;
    expect([for (final c in clips) c.region], ['US', 'UK']);
    expect(clips.first.credit, 'Speaker US, CC BY-SA 4.0, via Wikimedia Commons');
    expect(clips.first.mimeType, 'audio/mpeg');
    expect(
        (await sdk.knowledge.getAudioClips(StableId(Sample.lookLexeme)))
            .valueOrNull,
        isEmpty);
    expect(sdk.packs.map((p) => p.packId), contains('en-audio'));
  });

  test('without an audio pack: no clips, the device voice speaks', () async {
    final (sdk, native, played) = await open(withAudio: false);
    expect(
        (await sdk.knowledge.getAudioClips(StableId(Sample.houseLexeme)))
            .valueOrNull,
        isEmpty);
    final r = (await sdk.speak('house', en)).valueOrNull!;
    expect(r.source, TtsSource.nativeOs);
    expect(native.spoken, ['house']);
    expect(played, isEmpty);
  });

  // Feature: pm-2-audio, Property AU3: TTS order
  // **Validates: Requirements 3.2**
  const texts = ['house', 'House', 'look', 'look up', 'nhà', 'xe đạp', 'zebra'];
  Glados2(any.intInRange(0, texts.length), any.bool, ExploreConfig(numRuns: 100))
      .test('a Word with a recording is played from the pack; other text, or a '
          'failing player, goes to the device voice', (i, failing) async {
    final (sdk, native, played) = await open(failingPlayer: failing);
    final text = texts[i];
    final language = text == 'nhà' || text == 'xe đạp' ? LanguageCode('vi') : en;
    final r = (await sdk.speak(text, language)).valueOrNull!;
    final hasClip = language == en && text.toLowerCase() == 'house';
    if (hasClip && !failing) {
      expect(r.source, TtsSource.localAsset);
      expect(r.providerName, 'pack-audio');
      expect(played.single.region, 'US');
      expect(native.spoken, isEmpty);
    } else {
      expect(r.source, TtsSource.nativeOs);
      expect(native.spoken, [text]);
      expect(played, isEmpty);
    }
  });
}
