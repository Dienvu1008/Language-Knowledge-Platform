import 'package:lexicon_core/lexicon_core.dart';

import 'consent.dart';

/// A voice offered by a provider for one language.
final class Voice {
  const Voice({
    required this.id,
    required this.name,
    required this.language,
    required this.providerName,
  });

  final String id;
  final String name;
  final LanguageCode language;
  final String providerName;

  @override
  bool operator ==(Object other) =>
      other is Voice &&
      other.id == id &&
      other.name == name &&
      other.language == language &&
      other.providerName == providerName;

  @override
  int get hashCode => Object.hash(id, name, language, providerName);
}

/// Which slot of the provider order served a request (Requirement 9.2).
enum TtsSource { localAsset, optionalProvider, nativeOs }

/// Outcome of a successful speak request.
final class SpeechResult {
  const SpeechResult({
    required this.providerName,
    required this.source,
    this.voiceId,
  });

  final String providerName;
  final TtsSource source;
  final String? voiceId;

  @override
  bool operator ==(Object other) =>
      other is SpeechResult &&
      other.providerName == providerName &&
      other.source == source &&
      other.voiceId == voiceId;

  @override
  int get hashCode => Object.hash(providerName, source, voiceId);

  @override
  String toString() => 'SpeechResult($providerName, $source, $voiceId)';
}

/// Text-to-speech capability. Independent of ASR and pronunciation
/// assessment (Requirement 9.9). Works for a single word or a full sentence
/// (Requirement 9.7).
abstract interface class TtsService {
  /// Speaks [text] in [language]. [voiceId] and [rate] are optional
  /// (Requirement 9.5). [rate] is a positive multiplier, 1.0 being normal.
  Future<Result<SpeechResult, LkpError>> speak(
    String text,
    LanguageCode language, {
    String? voiceId,
    double? rate,
  });

  /// Voices available for [language] (Requirement 9.6).
  Future<List<Voice>> listVoices(LanguageCode language);
}

/// One text-to-speech backend. Playback is the provider's concern; this
/// package has no audio or Flutter dependency.
abstract interface class TtsProvider {
  String get name;

  /// True when [speak] sends text off the device.
  bool get isCloud;

  /// True when the user has switched this provider on. Providers that are
  /// not enabled are skipped.
  bool get isEnabled;

  /// Whether this provider can speak [text] in [language] right now.
  Future<bool> canSpeak(String text, LanguageCode language);

  /// Plays [text]. May return a failure or throw; the chain falls back.
  Future<Result<void, LkpError>> speak(
    String text,
    LanguageCode language, {
    String? voiceId,
    double? rate,
  });

  Future<List<Voice>> listVoices(LanguageCode language);
}

/// Plays pre-recorded local audio assets (first slot of the order).
abstract interface class LocalAudioAssetProvider implements TtsProvider {}

/// The platform's built-in TTS. Needs no network (Requirement 9.1). A
/// Flutter-based implementation lives in the reference client.
abstract interface class NativeOsTtsProvider implements TtsProvider {}

/// Selects a provider in the order: local audio asset, enabled optional
/// provider, native OS provider (Requirement 9.2). Any provider failure,
/// exception, or unavailability falls back to the native provider
/// (Requirement 9.3).
///
/// A cloud provider without consent is skipped before any call is made to
/// it, so no text leaves the device (Requirements 9.8, 11.4).
final class TtsProviderChain implements TtsService {
  TtsProviderChain({
    required this.native,
    required this.consentStore,
    this.localAssets = const [],
    this.optionalProviders = const [],
  });

  final NativeOsTtsProvider native;
  final ConsentStore consentStore;
  final List<LocalAudioAssetProvider> localAssets;
  final List<TtsProvider> optionalProviders;

  @override
  Future<Result<SpeechResult, LkpError>> speak(
    String text,
    LanguageCode language, {
    String? voiceId,
    double? rate,
  }) async {
    if (text.trim().isEmpty) {
      return const Failure(
          ValidationError('Text to speak is empty.', field: 'text'));
    }
    if (rate != null && (!rate.isFinite || rate <= 0)) {
      return const Failure(
          ValidationError('Speech rate must be positive.', field: 'rate'));
    }

    for (final p in localAssets) {
      if (await _tryProvider(p, text, language, voiceId, rate)) {
        return Success(SpeechResult(
            providerName: p.name, source: TtsSource.localAsset, voiceId: voiceId));
      }
    }
    for (final p in optionalProviders) {
      if (!p.isEnabled) continue;
      if (p.isCloud &&
          (await requireCloudConsent(consentStore, p.name)).isFailure) {
        continue;
      }
      if (await _tryProvider(p, text, language, voiceId, rate)) {
        return Success(SpeechResult(
            providerName: p.name,
            source: TtsSource.optionalProvider,
            voiceId: voiceId));
      }
    }
    return _speakNative(text, language, voiceId, rate);
  }

  Future<bool> _tryProvider(TtsProvider p, String text, LanguageCode language,
      String? voiceId, double? rate) async {
    try {
      if (!await p.canSpeak(text, language)) return false;
      final r = await p.speak(text, language, voiceId: voiceId, rate: rate);
      return r.isSuccess;
    } catch (_) {
      return false;
    }
  }

  Future<Result<SpeechResult, LkpError>> _speakNative(
      String text, LanguageCode language, String? voiceId, double? rate) async {
    final List<Voice> voices;
    try {
      voices = await native.listVoices(language);
    } catch (_) {
      return Failure(ProviderUnavailableError(
          'Native speech provider is unavailable for language $language.'));
    }
    if (voices.isEmpty) {
      return Failure(NotFoundError('No voice is installed for language '
          '$language.'));
    }
    if (voiceId != null && !voices.any((v) => v.id == voiceId)) {
      return Failure(NotFoundError(
          'Voice "$voiceId" is not available for language $language.'));
    }
    final Result<void, LkpError> r;
    try {
      r = await native.speak(text, language, voiceId: voiceId, rate: rate);
    } catch (_) {
      return Failure(ProviderUnavailableError(
          'Native speech provider failed for language $language.'));
    }
    if (r case Failure(:final error)) return Failure(error);
    return Success(SpeechResult(
        providerName: native.name,
        source: TtsSource.nativeOs,
        voiceId: voiceId));
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async {
    final voices = <Voice>[];
    Future<void> collect(TtsProvider p) async {
      try {
        voices.addAll(await p.listVoices(language));
      } catch (_) {
        // A failing provider contributes no voices.
      }
    }

    for (final p in localAssets) {
      await collect(p);
    }
    for (final p in optionalProviders) {
      if (!p.isEnabled) continue;
      if (p.isCloud &&
          (await requireCloudConsent(consentStore, p.name)).isFailure) {
        continue;
      }
      await collect(p);
    }
    await collect(native);
    return voices;
  }
}
