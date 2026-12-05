import 'package:lexicon_core/lexicon_core.dart';

import 'json_schema_validator.dart';

/// Minimal consent check used before any cloud request (Requirement 14.9).
///
/// `ai_engine` may not depend on `speech_engine`, so this mirrors its
/// `ConsentStore.hasConsent`; the SDK adapts one to the other.
abstract interface class AiConsentGate {
  /// True only when the latest decision for [providerName] is a grant.
  Future<bool> hasConsent(String providerName);
}

/// A request to an AI provider. [text] may be user text.
final class AiRequest {
  const AiRequest({required this.task, required this.text, this.parameters = const {}});

  /// Task identifier, e.g. `explain_sense`.
  final String task;
  final String text;
  final Map<String, Object?> parameters;
}

/// Raw provider response: already-decoded JSON in [output].
final class AiResponse {
  const AiResponse({required this.output, required this.modelId});

  final Object? output;
  final String modelId;
}

/// Contract implemented by each AI provider or local model (Requirement 14.2).
abstract interface class AiProviderAdapter {
  String get providerName;

  /// True when [request] sends data off the device.
  bool get isCloud;

  Future<AiResponse> request(AiRequest request);
}

/// AI-generated content. A distinct type from every authoritative
/// `lexicon_core` entity; no repository accepts it (Requirements 14.6, 14.7).
final class AiContent {
  const AiContent({
    required this.content,
    required this.providerName,
    required this.modelId,
    required this.timestamp,
  });

  /// Schema-validated provider output.
  final Object? content;
  final String providerName;
  final String modelId;
  final DateTime timestamp;

  ContentOrigin get contentOrigin => ContentOrigin.aiGenerated;
  VerificationStatus get verificationStatus => VerificationStatus.unverified;
}

abstract interface class AiEngine {
  Future<Result<AiContent, LkpError>> generate(AiRequest request,
      {required JsonSchema outputSchema});
}

/// Default [AiEngine] over one registered [AiProviderAdapter]. The MVP ships
/// no production adapter (Requirement 14.10).
final class DefaultAiEngine implements AiEngine {
  DefaultAiEngine({
    required this.provider,
    required this.consentGate,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AiProviderAdapter provider;
  final AiConsentGate consentGate;
  final DateTime Function() _clock;

  @override
  Future<Result<AiContent, LkpError>> generate(AiRequest request,
      {required JsonSchema outputSchema}) async {
    if (provider.isCloud && !await consentGate.hasConsent(provider.providerName)) {
      return Failure(ConsentRequiredError(
          'Consent required for cloud provider ${provider.providerName}.'));
    }

    final AiResponse response;
    try {
      response = await provider.request(request);
    } catch (_) {
      // Do not include the exception text: it may echo user text.
      return Failure(ProviderUnavailableError(
          'Provider ${provider.providerName} failed.'));
    }

    final List<String> violations;
    try {
      violations = validateJsonSchema(response.output, outputSchema);
    } catch (_) {
      return const Failure(
          AiSchemaValidationError('Output schema could not be applied.'));
    }
    if (violations.isNotEmpty) {
      return Failure(AiSchemaValidationError(
          'Provider output failed schema validation: ${violations.join('; ')}'));
    }

    return Success(AiContent(
      content: response.output,
      providerName: provider.providerName,
      modelId: response.modelId,
      timestamp: _clock(),
    ));
  }
}
