# SDK Design

`lexicon_sdk` is the only package a Consuming_App depends on.

## Surface
- Single entry point `LexiconSdk`, created by `LexiconSdkBuilder`, which composes registered capabilities.
- Capabilities: search, lookup, speech (TTS, ASR, pronunciation assessment), learning, AI (optional).
- `sdk.capability(kind)` reports whether a capability is available. Unregistered or offline capabilities report `unavailable` and do not affect others.
- Interfaces use `lexicon_core` types only. The SDK exposes no Drift types, SQL, table names or database file layout.
- Every public operation returns `Result<T, LkpError>`. It does not throw to the caller.
- A `LkpLogger` interface records structured diagnostic events. It must not log user notes, recordings or text sent for cloud processing.

## Semantic versioning policy
The SDK follows [Semantic Versioning 2.0.0](https://semver.org): `MAJOR.MINOR.PATCH`.

| Change | Bump |
|---|---|
| Removing or renaming a public type, method or field; changing a signature, return type or `LkpError` variant meaning; changing observable behavior that consumers rely on | MAJOR |
| Adding a capability, method, optional parameter, entity field or `LkpError` subtype in a backward-compatible way | MINOR |
| Bug fixes, performance work, documentation, internal refactors with no public change | PATCH |

Rules:
1. The public API is everything exported from `package:lexicon_sdk/lexicon_sdk.dart` and the `lexicon_core` types it re-exports. Anything under `src/` is private.
2. Before 1.0.0, MINOR bumps may include breaking changes and must be called out in the changelog.
3. Deprecate for at least one MINOR release (with `@Deprecated` and a migration note) before removing in the next MAJOR.
4. Database schema and Dataset_Release format are versioned separately. A User_Database schema change ships with a migration and does not by itself require a MAJOR bump. A change that makes old Dataset_Releases unreadable is a MAJOR change, with the supported release range stated in the changelog.
5. Internal packages are versioned in lockstep with the SDK in the mono-repo. Their direct use by apps is unsupported.
6. Every release has a changelog entry listing breaking, added, deprecated and fixed items.
7. Adding a TTS, ASR or AI provider adapter is a MINOR (or no) change to the SDK and never changes Lookup_Engine or Learning_Engine interfaces.
