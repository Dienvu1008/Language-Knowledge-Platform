# AI Engine

Package: `ai_engine`. Depends only on `lexicon_core`. The MVP ships interfaces and a provider-adapter contract, with no production AI features. See [ADR 0005](adr/0005-ai-adapter-only-mvp.md).

```dart
abstract class AiProviderAdapter {
  Future<AiResponse> request(AiRequest request);
}
abstract class AiEngine {
  Future<Result<AiContent, AiError>> generate(AiRequest request, {required JsonSchema outputSchema});
}
```

## Rules
- `generate` calls the registered adapter and validates the raw response against `outputSchema`. A non-conforming response returns a validation error and no `AiContent`.
- Successful content is wrapped in `AiContent {contentOrigin: aiGenerated, providerName, modelId, timestamp, verificationStatus: unverified}`.
- `AiContent` is a distinct type from authoritative entities. The SDK AI surface returns `AiContent`, never `WordSense` or `Translation`.
- No repository method accepts `AiContent`, and `ai_engine` does not import `lexicon_data`. AI output therefore cannot be written into Knowledge_Database.
- Cloud use requires consent through the `ConsentStore` pattern, checked before any request leaves the device.
- If the AI engine is unregistered or offline, the SDK reports the capability `unavailable`, and search, lookup, TTS, saved vocabulary and collections continue normally.
- Any AI-generated record that is ever stored must keep a Verification_Status other than human-verified until a human reviews it.
