// pm-2-audio task 4.3: the speaker button plays the recording of an audio
// pack, and the entry shows its credit.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:reference_client/reference_client.dart';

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
  late LexiconSdk sdk;
  final native = _Native();
  final played = <AudioClip>[];

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('client_audio_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: Directory('${tmp.path}/packs'),
        version: 'p1',
        tierAssignment: tiers));
    final audio = await writeAudioPack(
      directory: Directory('${tmp.path}/packs'),
      language: LanguageCode('en'),
      version: 'p1',
      sourceRelease: 's1',
      clips: [
        AudioPackClip(
          mediaAssetId: 'commons:En-us-house.ogg',
          lexemeId: Sample.houseLexeme,
          bytes: Uint8List.fromList([1, 2, 3]),
          licenseId: 'CC-BY-SA-4.0',
          credit: 'Speaker, CC BY-SA 4.0, via Wikimedia Commons',
          sourceReference: 'https://commons.wikimedia.org/wiki/File:En-us-house.ogg',
          region: 'US',
        ),
      ],
    );
    sdk = (await (LexiconSdkBuilder()
              ..withTtsProviders(native: native)
              ..withAudioPlayer((clip) async => played.add(clip)))
            .openPacks(packs: [for (final p in split.packs) p.file, audio.file]))
        .valueOrNull!;
  });
  tearDownAll(() async {
    await sdk.close();
    tmp.deleteSync(recursive: true);
  });

  testWidgets('credit under the headword; the button plays the recording',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LexemeDetailScreen(
            sdk: sdk, lexemeId: StableId(Sample.houseLexeme))));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('audio-credit'))).data,
        'Audio (US): Speaker, CC BY-SA 4.0, via Wikimedia Commons');
    await tester.tap(find.byKey(const Key('speak-headword')));
    await tester.pumpAndSettle();
    expect(played.single.mediaAssetId, 'commons:En-us-house.ogg');
    expect(native.spoken, isEmpty);
  });
}
