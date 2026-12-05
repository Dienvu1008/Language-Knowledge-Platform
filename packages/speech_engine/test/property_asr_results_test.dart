import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:speech_engine/speech_engine.dart';

/// Fake ASR that returns whatever transcript it was configured with.
class _FakeAsr implements AsrService {
  _FakeAsr(this.text, this.language);

  final String text;
  final LanguageCode language;

  TranscriptionResult _result() =>
      TranscriptionResult(text: text, languageCode: language);

  @override
  Future<Set<LanguageCode>> supportedLanguages() async => {language};

  @override
  Future<Result<void, LkpError>> selectLanguage(LanguageCode language) async =>
      const Success(null);

  @override
  Future<Result<void, LkpError>> startMicrophoneInput() async =>
      const Success(null);

  @override
  Future<void> stopMicrophoneInput() async {}

  @override
  Future<Result<TranscriptionResult, LkpError>> recognizeWord() async =>
      Success(_result());

  @override
  Future<Result<TranscriptionResult, LkpError>> transcribeSentence() async =>
      Success(_result());
}

const _languages = ['en', 'vi', 'ja', 'fr', 'zh-Hant-TW', 'pt-BR'];
const _scoreNames = [
  'score',
  'confidence',
  'pronunciationScore',
  'accuracy',
  'fluency',
  'rating',
];

void main() {
  // Feature: language-knowledge-platform, Property 30: ASR never returns a pronunciation score
  // **Validates: Requirements 10.3**
  Glados2<String, int>(any.letters,
          any.intInRange(0, _languages.length),
          ExploreConfig(numRuns: 150))
      .test('ASR results carry only text and languageCode', (text, langIdx) async {
    final language = LanguageCode(_languages[langIdx]);
    final asr = _FakeAsr(text, language);

    Future<void> check(Result<TranscriptionResult, LkpError> r) async {
      await Future<void>.value();
      expect(r, isA<Success<TranscriptionResult, LkpError>>());
      final result = (r as Success<TranscriptionResult, LkpError>).value;

      // Contains the text and language.
      expect(result.text, text);
      expect(result.languageCode, language);

      // Equality is determined by exactly (text, languageCode).
      expect(result,
          TranscriptionResult(text: text, languageCode: language));
      expect(result.hashCode,
          TranscriptionResult(text: text, languageCode: language).hashCode);

      // No score-like member is exposed.
      final dyn = result as dynamic;
      for (final name in _scoreNames) {
        expect(() {
          switch (name) {
            case 'score':
              return dyn.score;
            case 'confidence':
              return dyn.confidence;
            case 'pronunciationScore':
              return dyn.pronunciationScore;
            case 'accuracy':
              return dyn.accuracy;
            case 'fluency':
              return dyn.fluency;
            default:
              return dyn.rating;
          }
        }, throwsA(isA<NoSuchMethodError>()), reason: name);
      }
      final repr = result.toString().toLowerCase();
      for (final name in _scoreNames) {
        expect(repr.contains(name.toLowerCase()), isFalse, reason: name);
      }
    }

    await check(await asr.recognizeWord());
    await check(await asr.transcribeSentence());
  });
}
