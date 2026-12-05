import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:speech_engine/speech_engine.dart';

enum _Mode { ok, unavailable, fails, throws }

class _Fake implements TtsProvider {
  _Fake(this.name, this.mode,
      {this.isCloud = false, this.isEnabled = true, this.voices = const []});

  @override
  final String name;
  final _Mode mode;
  @override
  final bool isCloud;
  @override
  final bool isEnabled;
  final List<Voice> voices;
  int calls = 0;

  @override
  Future<bool> canSpeak(String text, LanguageCode language) async {
    calls++;
    return mode != _Mode.unavailable;
  }

  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    calls++;
    if (mode == _Mode.throws) throw StateError('boom');
    if (mode == _Mode.fails) {
      return const Failure(ProviderUnavailableError('failed'));
    }
    return const Success(null);
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => voices;

  bool get succeeds => mode == _Mode.ok;
}

class _Local extends _Fake implements LocalAudioAssetProvider {
  _Local(super.name, super.mode);
}

class _Native extends _Fake implements NativeOsTtsProvider {
  _Native(super.name, super.mode, {super.voices});
}

final _lang = LanguageCode('vi');

// Feature: language-knowledge-platform, Property 29: TTS provider fallback order
// Validates: Requirements 9.2, 9.3, 9.4
void main() {
  Glados(any.intInRange(0, 1 << 30), ExploreConfig(numRuns: 150)).test(
      'Property 29: TTS provider fallback order', (seed) async {
    var bits = seed;
    int take(int n) {
      final v = bits % n;
      bits ~/= n;
      return v;
    }

    _Mode mode() => _Mode.values[take(4)];

    final locals = [_Local('local0', mode()), _Local('local1', mode())];
    final optionals = <_Fake>[];
    final consent = InMemoryConsentStore();
    for (var i = 0; i < 2; i++) {
      final cloud = take(2) == 1;
      final enabled = take(2) == 1;
      final granted = take(2) == 1;
      final p = _Fake('opt$i', mode(), isCloud: cloud, isEnabled: enabled);
      optionals.add(p);
      if (granted) await consent.grant(p.name, DateTime.utc(2024));
    }
    final hasVoice = take(2) == 1;
    final native = _Native('native', mode(),
        voices: hasVoice
            ? [
                Voice(
                    id: 'v1',
                    name: 'v1',
                    language: _lang,
                    providerName: 'native')
              ]
            : const []);

    final chain = TtsProviderChain(
        native: native,
        consentStore: consent,
        localAssets: locals,
        optionalProviders: optionals);

    final result = await chain.speak('xin chào', _lang);

    // Model of the expected selection.
    String? expectedName;
    TtsSource? expectedSource;
    for (final p in locals) {
      if (p.succeeds) {
        expectedName = p.name;
        expectedSource = TtsSource.localAsset;
        break;
      }
    }
    if (expectedName == null) {
      for (final p in optionals) {
        if (!p.isEnabled) continue;
        if (p.isCloud && !await consent.hasConsent(p.name)) continue;
        if (p.succeeds) {
          expectedName = p.name;
          expectedSource = TtsSource.optionalProvider;
          break;
        }
      }
    }
    if (expectedName == null && hasVoice &&
        (native.mode == _Mode.ok || native.mode == _Mode.unavailable)) {
      // The native provider is the last resort: canSpeak is not consulted.
      expectedName = native.name;
      expectedSource = TtsSource.nativeOs;
    }

    if (expectedName != null) {
      expect(result, isA<Success<SpeechResult, LkpError>>());
      final r = (result as Success<SpeechResult, LkpError>).value;
      expect(r.providerName, expectedName);
      expect(r.source, expectedSource);
    } else {
      expect(result.isFailure, isTrue);
      if (!hasVoice) {
        // Requirement 9.4: the error names the Language_Code.
        final err = (result as Failure<SpeechResult, LkpError>).error;
        expect(err.message, contains(_lang.toString()));
      }
    }

    // Providers after the selected one are never invoked.
    if (expectedSource == TtsSource.localAsset) {
      expect(optionals.every((p) => p.calls == 0), isTrue);
      expect(native.calls, 0);
    }
    if (expectedSource == TtsSource.optionalProvider) {
      expect(native.calls, 0);
    }
    // Skipped optional providers are never contacted.
    for (final p in optionals) {
      if (!p.isEnabled || (p.isCloud && !await consent.hasConsent(p.name))) {
        expect(p.calls, 0);
      }
    }
  });
}
