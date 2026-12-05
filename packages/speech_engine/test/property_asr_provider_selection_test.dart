import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:speech_engine/speech_engine.dart';

void main() {
  // Feature: language-knowledge-platform, Property 31: ASR provider selection decision table
  // **Validates: Requirements 11.3, 11.6, 11.7**
  Glados3<bool, bool, bool>(any.bool, any.bool, any.bool,
          ExploreConfig(numRuns: 200))
      .test('chooseAsrProvider follows the decision table',
          (deviceSupports, cloudSupports, hasConsent) {
    final result = chooseAsrProvider(
      deviceSupports: deviceSupports,
      cloudSupports: cloudSupports,
      hasConsent: hasConsent,
    );

    if (deviceSupports) {
      // 11.3: on-device is preferred regardless of cloud support/consent.
      expect(result, isA<Success<AsrProvider, LkpError>>());
      expect((result as Success<AsrProvider, LkpError>).value,
          AsrProvider.onDevice);
    } else if (cloudSupports && hasConsent) {
      // 11.6: cloud fallback only with consent.
      expect(result, isA<Success<AsrProvider, LkpError>>());
      expect((result as Success<AsrProvider, LkpError>).value,
          AsrProvider.cloud);
    } else {
      // 11.7: reject; no data sent.
      expect(result, isA<Failure<AsrProvider, LkpError>>());
      final error = (result as Failure<AsrProvider, LkpError>).error;
      if (!cloudSupports) {
        expect(error, isA<ProviderUnavailableError>());
      } else {
        expect(error, isA<ConsentRequiredError>());
      }
    }
  });
}
