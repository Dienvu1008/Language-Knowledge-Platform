# Speech Engine

Package: `speech_engine`. Depends only on `lexicon_core`. Three separate interfaces, so a transcription is never presented as a pronunciation score.

```dart
abstract class TtsService {
  Future<SpeechResult> speak(String text, LanguageCode language, {String? voiceId, double? rate});
  Future<List<Voice>> listVoices(LanguageCode language);
}
abstract class AsrService {
  Future<TranscriptionResult> transcribeWord(AudioInput input, LanguageCode language);
  Future<TranscriptionResult> transcribeSentence(AudioInput input, LanguageCode language);
}
abstract class PronunciationAssessor {
  Future<PronunciationAssessment> assess(AudioInput input, String referenceText, LanguageCode language);
}
```

## TTS
`TtsProviderChain` tries, in order: local audio asset, an enabled optional (cloud) provider, then `NativeOsTtsProvider`. Any provider error or unavailability falls back to native. If native has no voice for the language, the result is a voice-not-found error naming the `LanguageCode`. TTS is independent of ASR and the assessor, and native TTS needs no network.

## ASR
`TranscriptionResult` has only `text` and `languageCode`. It has no score field, so the type enforces that ASR returns no pronunciation score.

`chooseAsrProvider(deviceSupports, cloudSupports, hasConsent) -> ProviderChoice` is a pure function:
1. On-device supports the language: use on-device.
2. Otherwise, cloud supports it and consent is granted: use cloud.
3. Otherwise: reject and send no data.

## Pronunciation assessment
`PronunciationAssessment` has phoneme, vowel/consonant, syllable, word stress, sentence stress, rhythm, intonation and fluency scores. The MVP ships the interface with no implementation. `sdk.capability(pronunciationAssessment)` reports `unavailable`.

## Consent
`ConsentStore` is defined in `speech_engine` and implemented in `lexicon_data` against `consent_grants`. Any request that would send audio or text to a cloud provider without a recorded grant is rejected before data leaves the device.
