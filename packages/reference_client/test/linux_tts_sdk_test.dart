// release-readiness R6 (way A): on Linux there is no device voice;
// recordings of audio packs still play, other words fail with no voice.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:reference_client/reference_client.dart';

import 'linux_tts_fixture.dart';

void main() {
  late Directory tmp;
  late LexiconSdk sdk;
  final played = <AudioClip>[];

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('client_linux_tts_sdk_');
    sdk = await openLinuxSdk(tmp, played.add);
  });
  tearDownAll(() async {
    await sdk.close();
    tmp.deleteSync(recursive: true);
  });

  test('Linux gets the provider without voices', () {
    // flutter_tts sets a method channel handler when constructed.
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(deviceVoiceProvider(linux: true), isA<NoDeviceVoiceProvider>());
    expect(deviceVoiceProvider(linux: false), isA<FlutterNativeTtsProvider>());
  });

  test('a recording plays; a word without one fails with no voice', () async {
    final house = await sdk.speak('house', LanguageCode('en'));
    expect(house.isSuccess, isTrue);
    expect(played.single.mediaAssetId, 'commons:En-us-house.ogg');

    final look = await sdk.speak('look', LanguageCode('en'));
    expect(look.errorOrNull, isA<NotFoundError>());
    expect(played, hasLength(1));
    expect(sdk.capability(SdkCapability.tts), CapabilityStatus.available);
    expect((await sdk.listVoices(LanguageCode('vi'))).valueOrNull, isEmpty);
  });
}
