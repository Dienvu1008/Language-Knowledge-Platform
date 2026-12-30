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
- Search also matches inflected and alternative forms (`MatchedField.form`, since 0.10.0): "children" finds `child`, after exact headwords and before prefix matches.
- User content has ids starting with `u-` (`UserContentIds`), and its attribution says "Added by you" with `ContentOrigin.userCreated`.
- Deleting a saved user sense keeps the saved item, marked orphaned with its snapshot.

## German and translations by language
See [ADR 0012](adr/0012-german.md).
- German packs get a German tokenizer (`GermanStrategy`) with multiword headwords.
- Lookup of a German word with no entry returns the parts of the compound (`LookupMatchKind.compoundPart`, in word order) and `LookupResult.compound` (parts and linking elements). A word with its own entry is never split.
- Lookup of an English verb form or particle in a phrasal verb returns the phrase first ("looked up" → `look up`, `LookupMatchKind.multiword`), and `LookupResult.phrase` gives its span in the surrounding text ("looked up", "picked it up"); see [ADR 0018](adr/0018-inflected-phrasal-verbs.md). `phrase` is also set for a multiword expression that contains the token. Tokenization is unchanged.
- Lookup of a verb form or particle of a split verb ("Ich rufe dich an") returns the separable verb first (`LookupMatchKind.separableVerb`), then the stem's own entries.
- `sdk.knowledge.getTranslationsByLanguage(lexemeId, senseId:, languages:, includeIndirect:)` returns `TranslationEntry` values grouped by language in the order of `languages` (an app's Display_Languages, e.g. `[vi, en]`). A requested language with no direct translation gets indirect ones through English senses of the same part of speech, closest meaning first, when the English pack is installed: `isIndirect` is true, `viaSense` is the English sense and `viaTranslation` the English record that leads to the German word, each with its own source record for credit. Indirect translations are computed at read time and never stored.

## Chinese
See [ADR 0013](adr/0013-chinese.md).
- Chinese packs get `ChineseStrategy`: `sdk.tokenize` segments Han text into Words with the packs' `word_frequency` values (pack format 5) and the Chinese User_Entries, which count right after they are written.
- A Chinese Lexeme's lemma is its Simplified spelling. `sdk.knowledge.getForms` returns the Traditional spelling (`LexemeFormKind.traditional`) and the pinyin with tone marks (`LexemeFormKind.romanization`).
- Lookup finds a Word by either spelling, then lists its characters that are Words (`LookupMatchKind.characterPart`). Search matches Traditional spellings, exact and prefix.
- Translations into Vietnamese are mostly indirect through English (`getTranslationsByLanguage`, as for German). For Chinese, English nouns and proper nouns both qualify for a Chinese noun or proper noun, and a Word without a part of speech (CC-CEDICT only) goes through any English sense.

## Pronunciation audio
See [ADR 0014](adr/0014-pronunciation-audio.md).
- Audio packs (`<lang>-audio`, tier `audio`, pack format 6) are optional and depend on the language's core pack; open them with `openPacks` like any pack.
- `sdk.knowledge.getAudioClips(lexemeId)` returns `AudioClip` values: MP3 bytes, region, duration, license and the credit to show. Empty without an audio pack.
- `LexiconSdkBuilder.withAudioPlayer(play)`: with TTS providers registered, `sdk.speak(word, language)` plays the word's first recording through `play` before any other provider, and falls back to them when there is none or `play` throws. The SDK has no audio dependency; the app plays the bytes.

## Credits
See [ADR 0016](adr/0016-share-alike-distribution.md).
- `sdk.dataSources()` returns one `DataSource` per source, version, kind and license over the open packs, with the credit to show, the license URL, the source's home page and the Pack_Ids that hold it. Every pack carries its list in `pack_source`; older packs fall back to `source_attribution` and `media_asset`.
- `package:lexicon_sdk/licenses.dart` holds the license texts that must ship in full; `requiredLicenseTexts(sources)` picks those the open packs need. Creative Commons licenses are linked (`DataSource.licenseUrl`).
- An app shows a credits screen built from these (the Reference_Client's `CreditsScreen` is the example) and says that the dictionary data may be reused under CC BY-SA 4.0.

## Illustrations
See [ADR 0015](adr/0015-media-illustrations.md).
- Media packs (`<lang>-media`, tier `media`, pack format 7) are optional and depend on the language's core pack; open them with `openPacks` like any pack.
- `sdk.knowledge.getIllustrations(lexemeId)` returns `Illustration` values by rank: the artwork bytes, media type (`image/svg+xml` for emoji), license and the credit to show or list. Empty without a media pack.
- The SDK has no image or SVG dependency; the app draws the bytes (the Reference_Client uses `flutter_svg`) and may skip media types it cannot draw. An app showing the pictures must ship the licenses listed in `docs/data-sources-and-licensing.md`.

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
8. Each version gets a git tag `sdk-vMAJOR.MINOR.PATCH` on the commit of its changelog entry.

Current version: **0.10.0** (2026-12-24; 0.9.0 on 2026-12-21), for the first commercial app; it becomes 1.0.0 when that app is released (release-readiness R8). How the app depends on it (a checkout of the tag, a `git` dependency or published packages) is decided when the app's repository is set up; the workspace packages use `resolution: workspace` and path dependencies between them, which a `git` dependency must be tested with first.
