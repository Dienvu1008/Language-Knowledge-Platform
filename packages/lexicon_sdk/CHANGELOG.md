# Changelog

All notable changes to `lexicon_sdk` and the internal packages it re-exports. Versioning follows
the policy in [docs/sdk-design.md](../../docs/sdk-design.md). Internal packages are versioned in
lockstep with the SDK.

## Unreleased

- Example `download_release.dart` downloads every published layout: the packs of
  `data-2026.12.18` (`--languages`, `--packs`, dependencies added, each pack checked against
  `catalog.json`), and full releases in one `.gz` file or in `.gz` parts (checked against
  `SHA256SUMS.txt` and `release_manifest.json`). The default is still `data-2026.12.08`.
- The code is licensed under the Apache License 2.0 (`LICENSE`, `NOTICE` at the repository root, ADR 0017). The data packs keep CC BY-SA 4.0 (ADR 0016).

### Added
- `lookupToken` recognizes English phrasal verbs with an inflected verb (Quick Lookup L9b,
  ADR 0018): in "I looked up the word" a tap on "looked" or on "up" gives `look up` first
  (`LookupMatchKind.multiword`), "gave up" gives `give up`, "picked it up" gives `pick up` (one
  object pronoun between verb and particle). The verb's lemma comes from `LexemeForm` and the
  phrase must be a multiword headword of the packs; only its verb entries are returned. The
  exact lemma and the inflected form follow as before ("looked" still gives `look`). The
  tokenizer is unchanged. English only.
- `LookupResult.phrase`: the span of the surrounding text the multiword candidates belong to
  ("looked up", "picked it up"), when longer than the token; also set for a multiword
  expression containing the token. Optional constructor parameter, so existing code compiles.
- `DefaultLookupEngine.englishParticles` and `englishObjectPronouns`.
- `tool/lookup_bench.dart`: times `lookupToken` on real packs and prints the first candidates.

## 0.10.0 - 2026-12-24

Two changes asked for by Quick Lookup (its proposals L9a and L10). The SDK and its internal
packages are 0.10.0 (lockstep); git tag `sdk-v0.10.0`. Same pack formats as 0.9.0.

### Breaking

- `MatchedField` has a new value `form`. An exhaustive `switch` over `MatchedField` needs a
  case for it (before 1.0.0 a MINOR version may break, versioning rule 2).

### Added

- Search matches inflected and alternative forms (`LexemeForm` other than `lemma` and
  `traditional`): "children" finds `child`, "Häuser" `Haus`, "went" `go`. Such hits have
  `matchedField` `form` and `matchKind` `exact`; they rank after exact headwords and before
  prefix matches. The query is compared as typed, in lower case and with a capital first letter.
  A form match does not suppress spelling suggestions (Requirement 5.3); `MultiPackSearchEngine`
  already behaved this way and the single-pack engine now does too.
- `uninflectedLanguages` (`{'vi'}`): languages whose `plural`, `inflection`, `comparative` and
  `superlative` forms are not inflections. The Vietnamese packs store words that combine with a
  lemma that way ("cái" is a form of 919 lexemes in 2026.12.18). Search ignores those forms
  (alternative spellings still match), and lookup reads them only when nothing else matched.
  Measured with the 16 packs of 2026.12.18 through Quick Lookup's golden lists: search p50
  140 ms warm, no form hits for "người", "nhà", "cái", "con".

### Fixed

- `lookupToken` returns the inflected-form candidate also when the token is a lemma of its own
  (Requirement 6.6): "looked" gives the adjective `looked` and the verb `look`, ordered as
  before by relevance and then by sense count. Forms were read only when nothing else matched,
  except for Chinese; Vietnamese keeps that rule (`uninflectedLanguages`). With the real packs,
  "looked" gives `look` first, "Häuser" `Haus`, "ging" `gehen`; "better" now gives `good` and
  `well` before the lemma `better`.

## 0.9.0 - 2026-12-21

The first versioned SDK, for the first commercial app (release-readiness R8). It collects every
change since the MVP; 1.0.0 follows at the app's release. The SDK and its internal packages are
0.9.0 (lockstep); git tag `sdk-v0.9.0`.

Data: opens Dataset_Releases and packs of format 1 to 7 (dictionary packs 5, audio packs 6,
media packs 7); checked with the 16 packs of Dataset_Release 2026.12.18
(`docs/releases/2026.12.18-bundle.md`).

### Fixed
- Search with several packs (release-readiness task 6.4, 6.5), measured on a Galaxy Note10+
  with the 2026.12.18 packs: search p95 en 429 → 57 ms, de 397 → 72 ms; "the" 759 → under
  70 ms.
  - The spelling-suggestion trigram query and the definition query keep the FTS matches
    outermost (`CROSS JOIN`); SQLite had scanned every lexeme of the language. Same results.
  - A definition search matching more than 5,000 senses of a pack takes its candidates
    unranked (`KnowledgeSearchEngine.defaultDefinitionRankLimit`): ranking tens of thousands
    of matches cost 85 to 200 ms, and they say little about the query. Headword matches still
    come first.
  - Lexeme and WordSense reads skip `media_link` when a pack has none (one query per record
    before; empty in every 2026.12.18 pack): German lookup of "mit" 140 → 54 statements.
- Search of a Chinese query no longer scans every lexeme and its forms for Traditional
  spellings: 28 s → 76 ms over the zh and en packs of 2026.12.16 (`学习`, any language).
- `tool/pack_spot_check.dart --selection tiers.tsv` leaves Words outside the selection out of
  the full release side and compares exact headword hits only, so a correct split prints
  `ALL SAME` and exits 0; Chinese words are checked too.

### Changed
- `package:sqlite3` 3.x (SQLite with FTS5 bundled through build hooks on every platform) and
  drift 2.36; `sqlite3_flutter_libs` is not needed. sqlite3's `dispose()` is now `close()`.

### Added
- Bundled packs (release-readiness R4, R5; `docs/shipping-packs.md`):
  `LexiconSdkBuilder.openBundledPacks(directory, appVersion, verificationState)` opens the
  packs shipped with an app in place, read-only, checking size and SHA-256 against
  `catalog.json` once per app version; `LexiconSdk.packProblems` lists packs left out
  (`BundledPackProblem`, `BundledPackIssue`). `lexicon_data`: `checkBundledPacks`,
  `BundledPackCheck`. Tool `lexicon_sdk/tool/bundle_check.dart`.
- Credits (release-readiness R2, R3; ADR 0016):
  - `DataSource` and `licenseUrlFor` (`lexicon_core`); `LexiconSdk.dataSources()` returns the
    sources of the open packs, merged, with license, credit, home page and Pack_Ids.
  - `package:lexicon_sdk/licenses.dart`: `LicenseText`, `notoEmojiLicenseText`,
    `unicodeLicenseText`, `bundledLicenseTexts`, `requiredLicenseTexts`.
  - `lexicon_data`: optional `pack_source` table written by the splitter and the audio and media
    pack writers; `KnowledgePackSet.dataSources`, `KnowledgeRepositories.dataSources`; in
    `pack_tools.dart` `writePackSources`, `readPackSources`, `contentSources`,
    `fallbackPackSources`, `manifestSources`, `mergeDataSources`, `sqliteRows`.
  - `import_pipeline/tool/add_pack_sources.dart` adds `pack_source` to existing packs.
  - Reference_Client: `CreditsScreen`; five platform folders.
- Illustrations (ADR 0015):
  - `Illustration` (`lexicon_core`); `SdkKnowledge.getIllustrations(lexemeId)` returns a
    Lexeme's pictures from the media packs with bytes, media type and credit; the app draws
    them.
  - `lexicon_data`: `PackTier.media`; `KnowledgeDatabase.mediaPackFormatVersion` (7) with the
    `media_data` and `illustration` tables; `KnowledgePackSet.illustrations` and `hasMedia`,
    `KnowledgeRepositories.illustrations`; `writeMediaPack`, `MediaPackArtwork`,
    `MediaPackLink` and `createMediaTables` in `pack_tools.dart` (the first three also in
    `package:lexicon_sdk/testing.dart`).
  - `import_pipeline`: CLDR annotation, `emoji-test.txt` and Noto readers, `matchEmoji`
    (design M4), `buildMediaPacks`; tools `build_media_packs.dart` and `media_sample.dart`.
  - Reference_Client: draws the first SVG picture with `flutter_svg` and its credit; a
    licenses button lists the Noto Emoji and Unicode CLDR licenses.
  - **Possibly breaking:** an exhaustive `switch` over `PackTier` needs a case for `media`.
- Pronunciation audio (ADR 0014):
  - `AudioClip` (`lexicon_core`); `SdkKnowledge.getAudioClips(lexemeId)`;
    `LexiconSdkBuilder.withAudioPlayer(play)`, which puts a recording player first in the TTS
    chain when audio packs are open.
  - `lexicon_data`: `PackTier.audio`; `KnowledgeDatabase.audioPackFormatVersion` (6) with the
    `audio_clip` table; `KnowledgePackSet.audioClips` and `hasAudio`,
    `KnowledgeRepositories.audioClips`; `writeAudioPack`, `AudioPackClip` and
    `createAudioClipTable` in `pack_tools.dart` and `package:lexicon_sdk/testing.dart`.
  - `import_pipeline`: the Kaikki adapter keeps each entry's Commons recordings, written to
    `lexeme_audio` in `release_metadata.sqlite`; `CommonsMetadata`, `allowedCommonsLicense`,
    `chooseRecordings`, `commonsMp3Url`, `Mp3Downloads`, `EncodedCache`, `ffmpegEncoder`,
    `buildAudioPacks`; tools `build_audio_packs.dart` and `audio_sample.dart`;
    `lexicon_sdk/tool/audio_spot_check.dart`.
  - Reference_Client: plays recordings with `audioplayers` and shows their credit; `PACKS`
    lists pack files to open.
  - **Possibly breaking:** an exhaustive `switch` over `PackTier` needs a case for `audio`.
- Chinese (ADR 0013):
  - Chinese packs get `ChineseStrategy` (`lexicon_core`): Han text is segmented into Words by
    the most probable path (`ChineseSegmenter`), with the Zipf values of the packs and the
    Chinese User_Entries. Lookup of a Word also returns each of its characters that is a Word
    (`LookupMatchKind.characterPart`, not counted for `isAmbiguous`) and, for Chinese, Words
    whose Traditional spelling is the token even when the token is also a lemma.
  - `LexemeFormKind.traditional` and `LexemeFormKind.romanization` (pinyin with tone marks);
    the lemma of a Chinese Lexeme is its Simplified spelling.
  - Search matches Chinese queries against Traditional spellings (exact and prefix).
  - Pack format 5: the `word_frequency` table in Chinese packs;
    `KnowledgePackSet.wordFrequencies` and `KnowledgeRepositories.wordFrequencies`. Format 4
    packs open unchanged (the segmenter then uses the lemmas with the default value).
  - `lexicon_core`: `pinyinWithToneMarks`, `pinyinWithoutTones`, `pinyinKey`, `isHanRune`.
  - `lexicon_data`: `SplitConfig.wordFrequencies`; `writeChineseSampleRelease`,
    `writeRandomChineseRelease`, `ChineseSample` and `ChineseWord` in `pack_testing.dart` and
    `package:lexicon_sdk/testing.dart`; random releases may include Chinese.
  - `import_pipeline`: `CedictAdapter` (`cedict` in build configs); Chinese entries of Kaikki
    (Simplified lemma, Traditional and pinyin forms, Mandarin only); the Chinese merge key
    (Simplified lemma and toneless pinyin); build config `segmentation` for the example
    linker; selection option `segmentation` and `word_frequencies.tsv`;
    `split_release --frequencies`; `tool/chinese_spot_check.dart` in `lexicon_sdk`.
  - **Possibly breaking:** an exhaustive `switch` over `LexemeFormKind` or `LookupMatchKind`
    needs cases for the new values.
  - After the first Chinese trial: English Wiktionary translations into Mandarin are read
    from `cmn` items too and keep the Simplified part of "詞典 /词典"
    (`KaikkiAdapter.mandarinSimplified`); zhwiktionary redirect stubs are skipped
    (`KaikkiAdapter.isRedirectGloss`); Chinese senses follow each source's dump order;
    indirect translations of a Chinese Word treat noun and name as one, and a lexeme with part
    of speech `unknown` goes through any English sense; the Chinese merge step no longer scans
    a table per lexeme.
- German (ADR 0012):
  - German packs get `GermanStrategy`. Lookup returns the parts of an unknown compound
    (`LookupMatchKind.compoundPart`, `LookupResult.compound` with `CompoundSplit`) and the
    separable verb of a split verb first (`LookupMatchKind.separableVerb`).
  - `SdkKnowledge.getTranslationsByLanguage(lexemeId, senseId:, languages:, includeIndirect:)`
    returns `TranslationEntry` values grouped by language, with indirect translations through
    English (`isIndirect`, `viaSense`, `viaTranslation`) computed at read time.
  - `lexicon_interactive_text`: `CompoundSplitter`, `resolveSeparableVerb`,
    `germanSeparableParticles`, `germanClauseOpeners`, `CompoundLookupSupport` and
    `DefaultLookupEngine(compoundSupport:)`; `registerBuiltInStrategies(germanLookup:)`.
  - `lexicon_data`: `PivotTranslations`, `TranslationEntry`, `TranslationsWithTarget`;
    `KnowledgePackSet.singleWordLemmas` and `translationsWithTarget` (also on
    `KnowledgeRepositories`); `writeGermanSampleRelease` and `GermanSample` in
    `pack_testing.dart` and `package:lexicon_sdk/testing.dart`.
  - `import_pipeline`: Kaikki options `splitTranslationLists` and `linkBySenseIndex`;
    `readCuratedList` options `listSeparator`, `stripPrefixes` and `cleanup`;
    `tool/compare_packs.dart`.
  - After the first German trial: Kaikki option `translationIndexLanguages` (stable translation
    ids when a language is added); the example linker keeps sentences that translate a linked
    sentence and ranks sentences with more translation languages first (`LinkStats.keptTranslations`,
    `ExampleLinker(onStep:)`); `LemmaKeyFilter` skips lookups of n-grams that match nothing
    (same links, about 90% fewer queries); German stop words, applied per language;
    indirect translations only through the same part of speech, closest English sense first
    (`PivotTranslations(stopWords:)`); `tool/diff_rows.dart`; publish step timings
    (`StreamingImportPipeline(onPublishStep:)`, `tool/publish_probe.dart`).
  - **Possibly breaking:** an exhaustive `switch` over `LookupMatchKind` needs cases for the
    two new values.
- Private user dictionary (ADR 0011):
  - `LexiconSdk.userDictionary` (`SdkUserDictionary`): create, edit and delete entries, senses,
    translations and examples; add a sense to a dataset Lexeme or a translation to a dataset
    WordSense. User content is returned by `sdk.knowledge`, search, autocomplete and lookup,
    and can be saved and studied.
  - `SdkCapability.userDictionary`, available when a User_Database is open.
  - `ContentOrigin.userCreated`; `UserContentIds` and `userContentProvenance` (`lexicon_core`).
  - User_Database schema version 2 adds the tables `user_entry`, `user_sense`,
    `user_translation` and `user_example`. Existing files are upgraded on open.
  - `lexicon_data`: `UserDictionaryStore`, `UserTextRules`, `LayeredRepositories`,
    `userMigrationSteps`. `UserDatabaseMigrator` applies `userMigrationSteps` by default.
  - `lexicon_search`: `UserDictionarySearchEngine`; `MultiPackSearchEngine(preferred:)` and
    null entries in `languages`; `normalizeQuery` and `foldDiacritics` are exported.
  - **Possibly breaking:** an exhaustive `switch` over `ContentOrigin` or `SdkCapability` needs
    a case for the new value.
- Vocabulary selection (ADR 0010):
  - Pack format 4 (`KnowledgeDatabase.packFormatVersion`): an attribution text shared by a
    whole source is stored once in `source_attribution`. `getSourceRecord` returns the full text,
    so `SourceRecord` and the SDK API are unchanged. Releases stay format 3.
  - `MultiPackSearchEngine(engines, languages:)` skips packs that do not hold the query's
    source language.
  - `lexicon_data`: `compactAttributions` and `resolvedAttributionSql` in `pack_tools.dart`;
    `compareSplit(selection:)`; `SplitConfig.defaultTier` may be null (unlisted lexemes in no
    pack) and `SplitConfig.sources` lists selection inputs in each pack manifest.
  - `import_pipeline`:
    - form-of entries become `lexeme_form` rows of their lemma (`FormLinker`);
    - `release_metadata.sqlite` with sense tags and flags;
    - unreferenced source records are deleted at publish;
    - the `select_vocabulary` CLI (`runSelection`, `selectLanguage`, `assignTiers`,
      `scoreWord`, `SelectionRules`, cBpack reader);
    - `split_release --default-tier none --sources`;
    - tools `size_report`, `split_check --selection` and `word_signals`.
- Language packs (ADR 0009):
  - `LexiconSdkBuilder.openPacks(packs: ...)` opens several pack files as one Pack_Set. Reads,
    search, lookup and learning work across the packs. `openFiles` now delegates to it with one
    file and behaves as before.
  - `LexiconSdk.packs` and `LexiconSdk.installedLanguages`.
  - Newly exported: `PackInfo`, `PackTier`, `PackCatalog`, `CatalogEntry`, `PackPlan`,
    `PackManager`, `InstallReport` and `OrphanResolution`.
  - `package:lexicon_sdk/testing.dart` with sample releases and the splitter, for app tests.
  - Knowledge_Database format 3 adds the table `pack_info`. Format 1 and 2 files open as one
    pack named `legacy`.
  - `lexicon_data`: `KnowledgePackSet`, `PackManager`, `PackCatalog`,
    `OrphanResolver.resolveAcross`, `KnowledgeDatabaseInstaller.verifiedSwap`, and the libraries
    `pack_tools.dart` (splitter, lossless check) and `pack_testing.dart` (fixtures).
  - `lexicon_search`: `MultiPackSearchEngine`.
  - `import_pipeline`: the `split_release` CLI.
- Tatoeba example sentences (PM-1, ADR 0008):
  - `SdkKnowledge.getExamplesOfLexeme(lexemeId)` returns a lexeme's own examples, then the
    corpus sentences linked to it, by rank.
  - `SdkKnowledge.getTranslationsOfExample(exampleId)` returns translations as example
    sentences in their own language. Use `attributionForSourceRecord` for the credit of each
    sentence.
  - `ExampleRepository.getTranslations` (`lexicon_core`).
  - Knowledge_Database format 2 adds the tables `example_link` and `example_translation`, and
    the manifest field `formatVersion`. Format 1 releases (2026.12.08) still open; the new reads
    then return the old results.
  - `import_pipeline`:
    - `TatoebaAdapter`;
    - per-record license override on `RawRecord`;
    - `corpusSentence` and `sentenceTranslation` record types;
    - `ExampleLinker`;
    - `checkReleaseIntegrity`;
    - the `"sentenceCap"` build option.
- FSRS-6 scheduling (PM-6, ADR 0007):
  - `LexiconSdkBuilder.withSrsAlgorithm(SrsAlgorithmChoice)` chooses the algorithm for new
    flashcards. The default stays `SrsAlgorithmChoice.sm2`.
  - `SdkLearning.rescheduleFromHistory(flashcardId, {fsrs})` converts a card to FSRS by replaying
    its review history, and writes nothing if the replay fails.
  - Newly exported: `FsrsAlgorithm`, `FsrsGrade`, `fsrsGradeOf` and `reviewRatingOf`, which map
    between the 0 to 5 `ReviewRating` and the four FSRS buttons.
- `learning_engine`:
  - `FsrsAlgorithm` and `SrsDispatcher`, which schedules each card by its stored algorithm.
  - `LearningEngine.rescheduleFromHistory`.
  - `SrsState.algorithmData` for algorithm-specific state. It defaults to empty, and SM-2 JSON is
    unchanged.

### Changed
- None for existing consumers. SM-2 stays the default, and no User_Database migration is needed.
- Releases built by the import pipeline now record `formatVersion` 3 and carry an empty
  `pack_info` table. Older SDKs open them unchanged, since `user_version` stays 1.

### Notes
- Breaking for custom implementations of `ExampleRepository` only, because the interface gained
  `getTranslations`. That is allowed in a pre-1.0 MINOR release.
- Breaking for custom implementations of the `LearningEngine` interface only, because the
  interface gained `rescheduleFromHistory`. That is allowed in a pre-1.0 MINOR release under rule
  2 of the versioning policy. The SDK's own `DefaultLearningEngine` implements it.

## 0.1.0

First version (MVP, tasks 1 to 20 of `.kiro/specs/language-knowledge-platform/tasks.md`):
- `LexiconSdk` and `LexiconSdkBuilder`, with the search, lookup, speech, learning and optional AI
  capabilities.
- Every operation returns `Result<T, LkpError>`.
- Supports Dataset_Release 2026.12.08 (English-Vietnamese).
