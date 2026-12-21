// Shared by linux_tts_test.dart and linux_tts_sdk_test.dart: an SDK over
// the sample packs and an en audio pack with a recording of "house", with
// the Linux device voice (none). The two files are separate because SDK
// calls in a plain test() and in a testWidgets of the same file hang.
import 'dart:io';
import 'dart:typed_data';

import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:reference_client/reference_client.dart';

Future<LexiconSdk> openLinuxSdk(
    Directory tmp, void Function(AudioClip clip) onPlay) async {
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
        sourceReference:
            'https://commons.wikimedia.org/wiki/File:En-us-house.ogg',
        region: 'US',
      ),
    ],
  );
  return (await (LexiconSdkBuilder()
            ..withTtsProviders(native: deviceVoiceProvider(linux: true))
            ..withAudioPlayer((clip) async => onPlay(clip)))
          .openPacks(packs: [for (final p in split.packs) p.file, audio.file]))
      .valueOrNull!;
}
