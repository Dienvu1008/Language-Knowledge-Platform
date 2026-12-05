import 'package:ai_engine/ai_engine.dart';
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';

class _Gate implements AiConsentGate {
  @override
  Future<bool> hasConsent(String providerName) async => true;
}

class _Provider implements AiProviderAdapter {
  _Provider(this.output, this.name, this.model);
  final Object? output;
  final String name;
  final String model;
  @override
  bool get isCloud => false;
  @override
  String get providerName => name;
  @override
  Future<AiResponse> request(AiRequest request) async =>
      AiResponse(output: output, modelId: model);
}

const _schema = <String, Object?>{
  'type': 'object',
  'required': ['definition'],
  'properties': {
    'definition': {'type': 'string'},
  },
};

void main() {
  // Feature: language-knowledge-platform, Property 5: AI content defaults to unverified
  // **Validates: Requirements 2.6, 14.3**
  Glados3<String, String, int>(any.letterOrDigits, any.letterOrDigits,
          any.intInRange(0, 1000000), ExploreConfig(numRuns: 150))
      .test('schema-valid AiContent is AI-generated and unverified',
          (definition, provider, seconds) async {
    final now = DateTime.utc(2024).add(Duration(seconds: seconds));
    final engine = DefaultAiEngine(
      provider: _Provider({'definition': definition}, 'p$provider', 'm$seconds'),
      consentGate: _Gate(),
      clock: () => now,
    );
    final result = await engine.generate(
        const AiRequest(task: 'explain', text: 'hello'),
        outputSchema: _schema);
    final content = result.valueOrNull;
    expect(content, isNotNull);
    expect(content!.contentOrigin, ContentOrigin.aiGenerated);
    expect(content.verificationStatus, VerificationStatus.unverified);
    expect(content.verificationStatus, isNot(VerificationStatus.humanVerified));
  });

  // Feature: language-knowledge-platform, Property 5: AI content defaults to unverified
  // **Validates: Requirements 2.6, 14.3**
  Glados2<int, int>(any.intInRange(0, 3), any.intInRange(0, 1000),
          ExploreConfig(numRuns: 150))
      .test('AI-generated ProvenanceRecord cannot be constructed human-verified',
          (statusIndex, n) {
    ProvenanceRecord build(VerificationStatus status) => ProvenanceRecord(
          sourceName: 'src$n',
          licenseId: 'MIT',
          attributionText: 'attr',
          languageCode: LanguageCode('en'),
          importTimestamp: DateTime.utc(2024),
          datasetVersion: 'v$n',
          verificationStatus: status,
          contentOrigin: ContentOrigin.aiGenerated,
        );

    // Default factory status is unverified.
    final byDefault = ProvenanceRecord.aiGenerated(
      sourceName: 'src$n',
      licenseId: 'MIT',
      attributionText: 'attr',
      languageCode: LanguageCode('en'),
      importTimestamp: DateTime.utc(2024),
      datasetVersion: 'v$n',
    );
    expect(byDefault.verificationStatus, VerificationStatus.unverified);

    // Direct construction as human-verified is always rejected.
    expect(() => build(VerificationStatus.humanVerified), throwsArgumentError);
    expect(
        () => ProvenanceRecord.aiGenerated(
              sourceName: 'src$n',
              licenseId: 'MIT',
              attributionText: 'attr',
              languageCode: LanguageCode('en'),
              importTimestamp: DateTime.utc(2024),
              datasetVersion: 'v$n',
              verificationStatus: VerificationStatus.humanVerified,
            ),
        throwsArgumentError);

    // Any other status constructs fine.
    final status = VerificationStatus.values[statusIndex % 2 == 0 ? 0 : 1];
    expect(build(status).verificationStatus, status);
  });
}
