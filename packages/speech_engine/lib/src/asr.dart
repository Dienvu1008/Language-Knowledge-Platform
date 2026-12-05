import 'package:lexicon_core/lexicon_core.dart';

/// Transcription output. Contains only text and the language (Requirement
/// 10.3); there is deliberately no score or confidence field.
final class TranscriptionResult {
  const TranscriptionResult({required this.text, required this.languageCode});

  final String text;
  final LanguageCode languageCode;

  @override
  bool operator ==(Object other) =>
      other is TranscriptionResult &&
      other.text == text &&
      other.languageCode == languageCode;

  @override
  int get hashCode => Object.hash(text, languageCode);
}

/// Speech recognition capability (Requirement 10.2). Independent of the
/// pronunciation assessor (Requirement 10.1).
abstract interface class AsrService {
  /// Languages the service can recognise (language selection).
  Future<Set<LanguageCode>> supportedLanguages();

  /// Selects the language used by later recognitions.
  Future<Result<void, LkpError>> selectLanguage(LanguageCode language);

  /// Starts microphone capture. Audio is discarded after processing by
  /// default (Requirement 11.1).
  Future<Result<void, LkpError>> startMicrophoneInput();

  /// Stops microphone capture.
  Future<void> stopMicrophoneInput();

  /// Recognises a single word from the captured audio.
  Future<Result<TranscriptionResult, LkpError>> recognizeWord();

  /// Transcribes a sentence from the captured audio.
  Future<Result<TranscriptionResult, LkpError>> transcribeSentence();
}

/// Where an ASR request is served from.
enum AsrProvider { onDevice, cloud }

/// Decides the ASR provider for a language.
///
/// - On-device supports the language: on-device (Requirement 11.3).
/// - Otherwise cloud supports it and consent is granted: cloud (11.6).
/// - Otherwise reject; the caller must send no data (11.7). Missing consent
///   yields [ConsentRequiredError], no support yields
///   [ProviderUnavailableError].
Result<AsrProvider, LkpError> chooseAsrProvider({
  required bool deviceSupports,
  required bool cloudSupports,
  required bool hasConsent,
}) {
  if (deviceSupports) return const Success(AsrProvider.onDevice);
  if (!cloudSupports) {
    return const Failure(ProviderUnavailableError(
        'No ASR provider supports the requested language.'));
  }
  if (!hasConsent) {
    return const Failure(ConsentRequiredError(
        'Cloud ASR requires consent; no data was sent.'));
  }
  return const Success(AsrProvider.cloud);
}
