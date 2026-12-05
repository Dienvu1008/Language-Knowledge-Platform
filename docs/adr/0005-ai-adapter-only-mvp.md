# ADR 0005: AI is adapter-only in the MVP

Status: Accepted (approved by the user at the architecture review gate, task 3)

## Context
AI must be optional, clearly separate from authoritative data, and must not break offline features (Requirement 14). The MVP must not ship production AI features (Requirement 14.10).

## Options considered
1. Ship a concrete AI provider integration in the MVP.
2. Ship nothing AI-related until post-MVP.
3. Ship only the interfaces, schema validation and content typing, with no production provider.

## Decision
Option 3. `ai_engine` depends only on `lexicon_core` and provides:
- `AiProviderAdapter.request`.
- `AiEngine.generate(request, outputSchema)`, which validates the response against a JSON Schema and returns a typed error on mismatch.
- `AiContent` carrying `contentOrigin = aiGenerated`, provider name, model id, timestamp and `verificationStatus = unverified`.

No repository accepts `AiContent`, and `ai_engine` does not depend on `lexicon_data`. Cloud use is gated by consent through the `ConsentStore` pattern.

## Consequences
- AI output cannot enter Knowledge_Database by construction.
- With no provider registered, the SDK reports the AI capability as unavailable and every other capability works unchanged.
- Adding a provider later is a new adapter, with no change to Lookup_Engine or Learning_Engine interfaces.
- The contract is tested only with test doubles in the MVP, so it may need adjustment when a real provider arrives. The SDK versioning policy covers such changes.
