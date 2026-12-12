# SDK Design

`lexicon_sdk` is the only package a Consuming_App depends on.

## Surface
- Single entry point `LexiconSdk`, created by `LexiconSdkBuilder`, which composes registered capabilities.
- Capabilities: search, lookup, speech (TTS, ASR, pronunciation assessment), learning, user dictionary, AI (optional).
- `sdk.capability(kind)` reports whether a capability is available. Unregistered or offline capabilities report `unavailable` and do not affect others.
- Interfaces use `lexicon_core` types only. The SDK exposes no Drift types, SQL, table names or database file layout.
- Every public operation returns `Result<T, LkpError>`. It does not throw to the caller.
- A `LkpLogger` interface records structured diagnostic events. It must not log user notes, recordings or text sent for cloud processing.

## Language packs
- `LexiconSdkBuilder.openPacks(packs: [...], userDatabase: ...)` opens installed packs as one Pack_Set. `openFiles(knowledgeDatabase: f)` is the same with one file.
- `sdk.packs` lists the opened packs (`PackInfo`: Pack_Id, version, language, tier, dependencies). `sdk.installedLanguages` lists their languages. Tokenizers and multiword headwords are registered for those languages.
- Opening fails with `DatabaseOpenError` when a dependency is missing, two packs share a Pack_Id, or a file without `pack_info` is given with other files.
- `PackCatalog.parse(json)` reads a `catalog.json` and reports malformed input as `ValidationError`. `catalog.plan(installed)` lists the packs that are not installed, the updates and the missing dependencies.
- `PackManager(packDirectory:, userDatabase:)` works while the SDK is closed:
  - `install(file, entry)` verifies the SHA-256 and `pack_info`, then swaps the file atomically;
  - `remove(packId)` refuses while another pack depends on it;
  - `installed()` and `installedFiles()` list the installed packs.
  After each change, saved vocabulary is re-pointed or orphaned against the whole Pack_Set. Downloading packs is the app's job.
- `package:lexicon_sdk/testing.dart` exports sample releases and the splitter for app tests.

## Private user dictionary
See [ADR 0011](adr/0011-user-dictionary.md).
- `sdk.userDictionary` creates, edits and deletes the user's entries, senses, translations and examples. A sense can also be added to a dataset Lexeme, and a translation to a dataset WordSense. Dataset records are never changed.
- `SdkCapability.userDictionary` is available when a User_Database is open.
- User content is returned by `sdk.knowledge`, search, autocomplete and lookup together with the packs, and can be saved and studied like dataset senses. User results rank first within the same match kind. A multiword entry is one token for tap-to-look-up right after it is created.
- User content has ids starting with `u-` (`UserContentIds`), and its attribution says "Added by you" with `ContentOrigin.userCreated`.
- Deleting a saved user sense keeps the saved item, marked orphaned with its snapshot.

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
