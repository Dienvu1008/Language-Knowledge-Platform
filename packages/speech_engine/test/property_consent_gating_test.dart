import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:speech_engine/speech_engine.dart';

/// Fake cloud TTS provider that records every piece of text it receives,
/// including via canSpeak and speak.
class RecordingCloudTts implements TtsProvider {
  RecordingCloudTts(this.name);

  @override
  final String name;
  @override
  bool get isCloud => true;
  @override
  bool get isEnabled => true;

  final List<String> received = [];
  int calls = 0;

  @override
  Future<bool> canSpeak(String text, LanguageCode language) async {
    calls++;
    received.add(text);
    return true;
  }

  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    calls++;
    received.add(text);
    return const Success(null);
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async {
    calls++;
    return const [];
  }
}

class FakeNative implements NativeOsTtsProvider {
  final List<String> spoken = [];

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
        Voice(id: 'v', name: 'v', language: language, providerName: 'native')
      ];
}

final _en = LanguageCode('en');
final _t0 = DateTime.utc(2024);

/// Applies consent operations (0 = grant, 1 = withdraw, 2 = no-op) and
/// returns whether the final state is "granted".
Future<bool> _applyOps(ConsentStore store, String provider, List<int> ops) async {
  var i = 0;
  for (final op in ops) {
    final at = _t0.add(Duration(seconds: i++));
    if (op == 0) await store.grant(provider, at);
    if (op == 1) await store.withdraw(provider, at);
  }
  return store.hasConsent(provider);
}

void main() {
  final config = ExploreConfig(numRuns: 120);

  // Feature: language-knowledge-platform, Property 32: Consent gates cloud requests
  // **Validates: Requirements 11.4**
  Glados2<List<int>, String>(
    any.list(any.intInRange(0, 3)),
    any.nonEmptyLetterOrDigits,
    config,
  ).test('TTS chain sends nothing to a cloud provider without consent',
      (ops, text) async {
    final store = InMemoryConsentStore();
    final cloud = RecordingCloudTts('cloud');
    final native = FakeNative();
    final chain = TtsProviderChain(
        native: native, consentStore: store, optionalProviders: [cloud]);

    final consented = await _applyOps(store, 'cloud', ops);
    final result = await chain.speak(text, _en);
    await chain.listVoices(_en);

    expect(result.isSuccess, isTrue);
    if (!consented) {
      expect(cloud.calls, 0);
      expect(cloud.received, isEmpty);
      expect(native.spoken, [text]);
    } else {
      expect(cloud.received, contains(text));
    }
  });

  // Feature: language-knowledge-platform, Property 32: Consent gates cloud requests
  // **Validates: Requirements 11.4**
  Glados2<List<int>, String>(
    any.list(any.intInRange(0, 3)),
    any.nonEmptyLetterOrDigits,
    config,
  ).test('withdrawing consent after a grant stops all cloud data',
      (ops, text) async {
    final store = InMemoryConsentStore();
    final cloud = RecordingCloudTts('cloud');
    final chain = TtsProviderChain(
        native: FakeNative(), consentStore: store, optionalProviders: [cloud]);

    await _applyOps(store, 'cloud', ops);
    await store.grant('cloud', _t0.add(const Duration(days: 1)));
    await chain.speak(text, _en);
    expect(cloud.received, contains(text));

    await store.withdraw('cloud', _t0.add(const Duration(days: 2)));
    cloud.received.clear();
    cloud.calls = 0;
    await chain.speak(text, _en);
    await chain.listVoices(_en);
    expect(cloud.calls, 0);
    expect(cloud.received, isEmpty);
  });

  // Feature: language-knowledge-platform, Property 32: Consent gates cloud requests
  // **Validates: Requirements 11.4**
  Glados3<bool, bool, bool>(any.bool, any.bool, any.bool, config).test(
      'ASR provider choice never selects cloud without consent',
      (deviceSupports, cloudSupports, hasConsent) {
    final r = chooseAsrProvider(
        deviceSupports: deviceSupports,
        cloudSupports: cloudSupports,
        hasConsent: hasConsent);
    if (!hasConsent) {
      expect(r, isNot(Success<AsrProvider, LkpError>(AsrProvider.cloud)));
      if (r case Success(:final value)) {
        expect(value, AsrProvider.onDevice);
      }
    }
    if (!hasConsent && !deviceSupports && cloudSupports) {
      expect(r.isFailure, isTrue);
      expect((r as Failure<AsrProvider, LkpError>).error,
          isA<ConsentRequiredError>());
    }
  });
}
