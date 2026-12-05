import 'package:lexicon_core/lexicon_core.dart';
import 'package:speech_engine/speech_engine.dart';
import 'package:test/test.dart';

void main() {
  group('chooseAsrProvider', () {
    Result<AsrProvider, LkpError> choose(bool d, bool c, bool g) =>
        chooseAsrProvider(deviceSupports: d, cloudSupports: c, hasConsent: g);

    test('prefers on-device whenever supported', () {
      for (final c in [true, false]) {
        for (final g in [true, false]) {
          expect(choose(true, c, g).valueOrNull, AsrProvider.onDevice);
        }
      }
    });

    test('falls back to cloud with support and consent', () {
      expect(choose(false, true, true).valueOrNull, AsrProvider.cloud);
    });

    test('rejects cloud without consent', () {
      expect(choose(false, true, false).errorOrNull, isA<ConsentRequiredError>());
    });

    test('rejects when cloud does not support the language', () {
      expect(choose(false, false, true).errorOrNull,
          isA<ProviderUnavailableError>());
      expect(choose(false, false, false).errorOrNull,
          isA<ProviderUnavailableError>());
    });
  });

  test('TranscriptionResult holds text and language code', () {
    final r = TranscriptionResult(text: 'hola', languageCode: LanguageCode('es'));
    expect(r.text, 'hola');
    expect(r.languageCode, LanguageCode('es'));
    expect(r, TranscriptionResult(text: 'hola', languageCode: LanguageCode('es')));
  });
}
