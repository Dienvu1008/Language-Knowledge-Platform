import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

/// The device voice for this platform: `flutter_tts` where it has a native
/// implementation, [NoDeviceVoiceProvider] on Linux (release-readiness R6).
NativeOsTtsProvider deviceVoiceProvider({bool? linux}) =>
    (linux ?? Platform.isLinux)
        ? const NoDeviceVoiceProvider()
        : FlutterNativeTtsProvider();

/// A device without a voice: no voices, so speaking a Word without a
/// recording fails with "No voice is installed" while recordings of audio
/// packs still play (release-readiness R6, way A). Used on Linux, where
/// `flutter_tts` has no implementation and every call would throw.
final class NoDeviceVoiceProvider implements NativeOsTtsProvider {
  const NoDeviceVoiceProvider();

  @override
  String get name => 'native-os';

  @override
  bool get isCloud => false;

  @override
  bool get isEnabled => false;

  @override
  Future<bool> canSpeak(String text, LanguageCode language) async => false;

  @override
  Future<Result<void, LkpError>> speak(
    String text,
    LanguageCode language, {
    String? voiceId,
    double? rate,
  }) async =>
      const Failure(
          ProviderUnavailableError('This device has no speech engine.'));

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => const [];
}

/// [NativeOsTtsProvider] backed by the platform's built-in speech engine via
/// `flutter_tts`. Works without a network (Requirement 9.1, 17.4).
final class FlutterNativeTtsProvider implements NativeOsTtsProvider {
  FlutterNativeTtsProvider({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  @override
  String get name => 'native-os';

  @override
  bool get isCloud => false;

  @override
  bool get isEnabled => true;

  @override
  Future<bool> canSpeak(String text, LanguageCode language) async =>
      (await listVoices(language)).isNotEmpty;

  @override
  Future<Result<void, LkpError>> speak(
    String text,
    LanguageCode language, {
    String? voiceId,
    double? rate,
  }) async {
    try {
      await _tts.setLanguage(language.tag);
      if (voiceId != null) {
        final voice = (await listVoices(language))
            .where((v) => v.id == voiceId)
            .firstOrNull;
        if (voice != null) {
          await _tts.setVoice({'name': voice.name, 'locale': language.tag});
        }
      }
      if (rate != null) await _tts.setSpeechRate((rate * 0.5).clamp(0.1, 1.0));
      await _tts.speak(text);
      return const Success(null);
    } catch (_) {
      return const Failure(
          ProviderUnavailableError('Native speech engine failed.'));
    }
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async {
    final raw = await _tts.getVoices;
    if (raw is! List) return const [];
    final voices = <Voice>[];
    for (final v in raw) {
      if (v is! Map) continue;
      final name = v['name']?.toString();
      final locale = v['locale']?.toString().replaceAll('_', '-');
      if (name == null || locale == null) continue;
      if (locale.toLowerCase().split('-').first != language.language) continue;
      voices.add(Voice(
          id: name, name: name, language: language, providerName: this.name));
    }
    return voices;
  }
}
