# Requirements Document

## Introduction

The Language Knowledge Platform (LKP) is a reusable, multilingual, local-first foundation of language knowledge. Independent consuming applications (a Dictionary App, a Language Learning App, and the LifeFlow Language Package) use it through stable SDK interfaces. The platform does not depend on any consuming application.

This document covers the MVP scope. The repository is empty (Phase 0 discovery finding), the stack is Flutter/Dart organised as a modular monolith, and storage is SQLite accessed through Drift. The initial dataset covers the English–Vietnamese language pair, but the domain model and core APIs are language-agnostic.

Out of MVP scope, and only kept possible by the architecture: full grammar curriculum, advanced pronunciation scoring, realtime conversational tutoring, cloud sync, multi-user collaboration, backend services, complex adaptive learning, and language pairs other than English–Vietnamese. Requirement 20 states the extensibility constraints that keep these additions possible.

The requirements are grouped as follows:
- Requirements 1–4: lexical knowledge, provenance, storage separation, and import.
- Requirements 5–8: search, interactive lookup, and lookup history.
- Requirements 9–11: speech.
- Requirements 12–13: learning.
- Requirements 14–15: AI boundaries and grammar and media integration.
- Requirements 16–20: SDK, reference client, quality, documentation, and extensibility.

## Glossary

- **Platform**: The Language Knowledge Platform, consisting of Dart packages that expose language knowledge, search, speech, learning, and optional AI services.
- **Knowledge_Database**: The shared, versioned, read-only-at-runtime SQLite database holding lexical, grammar, and media knowledge together with provenance.
- **User_Database**: The writable, independently versioned SQLite database holding saved vocabulary, collections, tags, notes, flashcards, review states, lookup history, and preferences.
- **Lexicon_Core**: The UI-free package that defines domain entities and repository interfaces.
- **Lexicon_Data**: The package that implements storage, migrations, and repository interfaces on SQLite through Drift.
- **Lexicon_Search**: The package that provides the search engine.
- **Lookup_Engine**: The UI-free component that resolves a token in context into dictionary results (the `lexicon_interactive_text` package).
- **Token**: A span of text in a rendered text that can be looked up, identified by its character offsets, surface text, and language.
- **Lookup_Context**: The tuple of token, surrounding sentence, source language, and originating content kind (definition, translation, example, usage note, or relation description).
- **Lookup_Session**: An ordered stack of lookup entries that backs one Lookup Bottom Sheet.
- **Lookup_History**: The persisted record of past lookups, stored in the User_Database.
- **Lexeme**: A dictionary headword in one language, with a part of speech and a set of forms.
- **LexemeForm**: An inflected, alternative, or regional form of a Lexeme.
- **WordSense**: One meaning of a Lexeme. Definitions, translations, examples, usage notes, and media attach to a WordSense when the source identifies it.
- **Translation**: A mapping from a WordSense, or a Lexeme when the sense is unknown, to a target-language expression.
- **ExampleSentence**: A sentence illustrating a WordSense or Lexeme, optionally with translations.
- **WordRelation**: A typed link between lexical items (synonym, antonym, related, derivation, word family, hypernym, hyponym).
- **Pronunciation**: Pronunciation metadata for a Lexeme or LexemeForm, including IPA, region, and optional audio asset reference.
- **Provenance_Record**: Metadata on a record: source, license, attribution, language, import timestamp, dataset version, verification status, content origin, and update history.
- **Verification_Status**: One of unverified, machine-verified, human-verified, or rejected.
- **Content_Origin**: One of human-authored, imported, or AI-generated.
- **Dataset_Release**: A versioned, immutable build of the Knowledge_Database.
- **Import_Pipeline**: The staged process Source → Import → Normalize → Validate → Enrich → Quality Review → Publish.
- **Import_Adapter**: A component that reads one external source format and maps it to the Platform domain model.
- **Speech_Engine**: The set of separate TTS, ASR, and Pronunciation_Assessor capabilities.
- **TTS_Service**: The text-to-speech capability with a native OS provider and optional providers.
- **ASR_Service**: The speech-to-text capability.
- **Pronunciation_Assessor**: The capability that scores pronunciation at phoneme, syllable, stress, rhythm, intonation, and fluency level. It is separate from the ASR_Service.
- **Learning_Engine**: The UI-free package that manages collections, saved vocabulary, flashcards, SRS scheduling, and review sessions.
- **SRS_Scheduler**: The component of the Learning_Engine that computes the next review time of a flashcard from review outcomes.
- **Saved_Vocabulary_Item**: A User_Database record that references a WordSense by stable identifier.
- **Collection**: A user-defined named group of Saved_Vocabulary_Items.
- **AI_Engine**: The optional package that calls AI providers through provider adapters.
- **AI_Provider_Adapter**: A component that translates AI_Engine requests into calls to one AI provider or local model.
- **SDK**: The `lexicon_sdk` package, which exposes the public, capability-based interface of the Platform to consuming applications.
- **Capability**: A named optional SDK feature (for example search, interactive lookup, tts, asr, learning, ai).
- **Consuming_App**: Any application that uses the SDK, including the Dictionary App, the Language Learning App, and the LifeFlow Language Package.
- **Reference_Client**: The minimal demo Flutter application that exercises the SDK.
- **Stable_Identifier**: An identifier of a Knowledge_Database record that remains unchanged across Dataset_Releases for the same logical record.
- **Language_Code**: A BCP 47 language tag identifying a language and optionally a script or region.
- **Diacritic_Folding**: Normalisation that matches Vietnamese text with and without diacritics.
- **CEFR_Level**: A reference proficiency level from A1 to C2, used as an advisory attribute.

## Requirements

### Requirement 1: Multilingual Lexical Model

**User Story:** As a developer of a Consuming_App, I want a language-agnostic lexical model with multiple senses per word, so that I can store and retrieve dictionary knowledge for any language.

#### Acceptance Criteria

1. THE Lexicon_Core SHALL define the entities Language, Lexeme, LexemeForm, WordSense, Translation, Pronunciation, ExampleSentence, WordRelation, and SourceRecord.
2. THE Lexicon_Core SHALL allow one Lexeme to own zero or more WordSenses.
3. THE Lexicon_Core SHALL identify every Language by a Language_Code.
4. WHEN a Translation source identifies the WordSense, THE Lexicon_Data SHALL link the Translation to that WordSense.
5. WHEN a Translation source does not identify the WordSense, THE Lexicon_Data SHALL link the Translation to the Lexeme and mark the sense as unknown.
6. THE Lexicon_Core SHALL store for each Lexeme a lemma, a Language_Code, a part of speech, and a Stable_Identifier.
7. THE Lexicon_Core SHALL store for each WordSense a definition text, a definition Language_Code, an order within its Lexeme, and a Stable_Identifier.
8. THE Lexicon_Core SHALL store for each Pronunciation an IPA string, an optional region tag, and an optional audio asset reference.
9. THE Lexicon_Core SHALL support the WordRelation types synonym, antonym, related, derivation, word family, hypernym, and hyponym.
10. THE Lexicon_Core SHALL support LexemeForm kinds lemma, plural, inflection, comparative, superlative, alternative spelling, and regional variant.
11. THE Lexicon_Core SHALL contain no references to a specific Language_Code pair.
12. THE Lexicon_Core SHALL contain no references to Flutter widgets or navigation.

### Requirement 2: Data Provenance

**User Story:** As a data steward, I want provenance on every record, so that licensing obligations and data quality can be audited.

#### Acceptance Criteria

1. THE Knowledge_Database SHALL associate every Lexeme, WordSense, Translation, ExampleSentence, Pronunciation, and WordRelation with a Provenance_Record.
2. THE Provenance_Record SHALL contain source name, license identifier, attribution text, Language_Code, import timestamp, dataset version, Verification_Status, and Content_Origin.
3. WHEN a record changes in a new Dataset_Release, THE Import_Pipeline SHALL append an entry to the update history of the Provenance_Record.
4. IF an import source lacks a license identifier, THEN THE Import_Pipeline SHALL reject the import and report the missing license.
5. THE Platform SHALL expose the attribution text of every displayed record through the SDK.
6. THE Knowledge_Database SHALL mark every record whose Content_Origin is AI-generated with Verification_Status other than human-verified until a human reviewer verifies the record.

### Requirement 3: Separation of Shared and User Data

**User Story:** As a user, I want my learning data kept apart from the shared dictionary, so that dictionary updates never destroy my progress.

#### Acceptance Criteria

1. THE Platform SHALL store shared knowledge in the Knowledge_Database and user data in the User_Database as two separate SQLite database files.
2. THE Platform SHALL open the Knowledge_Database in read-only mode during normal operation.
3. THE Lexicon_Data SHALL version the Knowledge_Database schema and the User_Database schema independently.
4. THE Lexicon_Data SHALL apply schema migrations to the User_Database in ordered, versioned steps.
5. WHEN the User_Database schema version is older than the application schema version, THE Lexicon_Data SHALL apply the pending migrations before serving any request.
6. IF a User_Database migration fails, THEN THE Lexicon_Data SHALL leave the User_Database unchanged and report the failure.
7. THE User_Database SHALL reference Knowledge_Database records by Stable_Identifier and SHALL NOT use cross-database foreign keys.
8. WHEN a new Dataset_Release replaces the Knowledge_Database, THE Lexicon_Data SHALL keep every User_Database record intact.
9. IF a Stable_Identifier referenced by a Saved_Vocabulary_Item no longer exists in a new Dataset_Release, THEN THE Lexicon_Data SHALL keep the Saved_Vocabulary_Item together with a snapshot of its headword and definition and flag it as orphaned.
10. WHERE a Dataset_Release supplies a mapping from a removed Stable_Identifier to a replacement Stable_Identifier, THE Lexicon_Data SHALL re-point the affected User_Database references to the replacement.
11. IF a Dataset_Release replacement fails verification, THEN THE Lexicon_Data SHALL keep the previous Knowledge_Database active.

### Requirement 4: Import Pipeline

**User Story:** As a data engineer, I want a staged and repeatable import pipeline, so that external datasets become validated, licensed, versioned releases.

#### Acceptance Criteria

1. THE Import_Pipeline SHALL execute the stages Source, Import, Normalize, Validate, Enrich, Quality Review, and Publish in that order.
2. THE Import_Pipeline SHALL read each external source through an Import_Adapter that implements one common adapter interface.
3. WHEN an Import_Adapter yields a record, THE Import_Pipeline SHALL attach a Provenance_Record that names the Import_Adapter's source and dataset version.
4. WHEN the Validate stage finds a record that violates a model constraint, THE Import_Pipeline SHALL exclude the record from publication and write a validation report entry that names the record and the violated constraint.
5. WHEN the Normalize stage processes text, THE Import_Pipeline SHALL apply Unicode NFC normalisation.
6. THE Import_Pipeline SHALL execute the Enrich stage as a separate stage whose output records carry their own Content_Origin and Verification_Status.
7. WHEN the Publish stage completes, THE Import_Pipeline SHALL write an immutable Dataset_Release with a version identifier, a content checksum, and a record count per entity type.
8. THE Import_Pipeline SHALL be runnable from a command-line entry point without a Flutter runtime.
9. WHEN the Import_Pipeline runs twice on identical inputs, THE Import_Pipeline SHALL produce Dataset_Releases with identical record content and identical Stable_Identifiers.
10. THE Platform SHALL include a documented assessment of Wiktionary, Kaikki/Wiktextract, Wikidata Lexemes, Tatoeba, and Wikimedia Commons covering license, attribution duty, quality, language coverage, field mapping, and provenance capture.
11. THE Platform SHALL document the license and attribution requirements of every source used in the English–Vietnamese MVP dataset before that source is imported.
12. THE Import_Pipeline SHALL import at least one source to produce the English–Vietnamese MVP Dataset_Release.
13. IF the license or attribution documentation of a source is incomplete, THEN THE Import_Pipeline SHALL refuse to import that source.
14. IF the license or attribution documentation of a source is incomplete, THEN THE Import_Pipeline SHALL produce no Dataset_Release from that source.

### Requirement 5: Dictionary Search

**User Story:** As a user, I want fast and forgiving offline search, so that I can find words by spelling, translation, or definition.

#### Acceptance Criteria

1. WHEN a query matches a headword exactly, THE Lexicon_Search SHALL return that Lexeme ranked ahead of non-exact matches.
2. WHEN a query is a prefix of one or more headwords, THE Lexicon_Search SHALL return the matching Lexemes as autocomplete suggestions.
3. WHEN a query matches no headword exactly, THE Lexicon_Search SHALL return spelling suggestions within an edit distance of 2 of the query.
4. WHEN a query matches the text of a Translation, THE Lexicon_Search SHALL return the Lexemes owning the matching WordSenses.
5. WHEN a query matches words in a definition, THE Lexicon_Search SHALL return the matching WordSenses.
6. THE Lexicon_Search SHALL apply Diacritic_Folding so that a query without Vietnamese diacritics matches headwords and translations that contain them.
7. WHEN a query contains both a Vietnamese diacritic variant and an exact diacritic match exists, THE Lexicon_Search SHALL rank the exact diacritic match first.
8. THE Lexicon_Search SHALL match multiword expressions, phrasal verbs, and collocations as single entries.
9. THE Lexicon_Search SHALL return structured results that contain the matched entity type, the matched field, the Stable_Identifier, the headword, a short gloss, and the Language_Code.
10. THE Lexicon_Search SHALL accept an optional filter by source Language_Code and target Language_Code.
11. THE Lexicon_Search SHALL run without network access or any external search service.
12. WHEN the Knowledge_Database contains 100,000 Lexemes, THE Lexicon_Search SHALL return autocomplete results within 100 ms at the 95th percentile on the benchmark reference device.
13. IF a query is empty or contains only whitespace, THEN THE Lexicon_Search SHALL return an empty result list.

### Requirement 6: Interactive Lookup

**User Story:** As a learner, I want to tap any word in a definition, translation, or example and see its meaning in context, so that I can explore vocabulary recursively without losing my place.

#### Acceptance Criteria

1. WHEN rendered text is supplied together with its source Language_Code, THE Lookup_Engine SHALL produce a list of Tokens with character offsets.
2. THE Lookup_Engine SHALL produce Tokens by language-aware segmentation and SHALL NOT produce Tokens by whitespace splitting or plain substring matching.
3. THE Lookup_Engine SHALL expose an operation `lookupToken(token, surroundingText, sourceLanguage, context)` that returns a lookup result.
4. WHEN a Token is part of a known multiword expression, phrasal verb, or collocation in the surrounding text, THE Lookup_Engine SHALL return the multiword entry ahead of the single-word entry.
5. WHEN a Token matches several Lexemes or WordSenses, THE Lookup_Engine SHALL return all candidates ordered by relevance to the Lookup_Context and mark the result as ambiguous.
6. WHEN a Token is an inflected form, THE Lookup_Engine SHALL resolve the Token to the Lexeme of its lemma.
7. THE Lookup_Engine SHALL preserve the Lookup_Context in every lookup result.
8. THE Lookup_Engine SHALL support Lookup_Contexts originating from definitions, translations, example sentences, usage notes, and relation descriptions.
9. IF a Token matches no Lexeme, THEN THE Lookup_Engine SHALL return a not-found result that contains the Token and the Lookup_Context.
10. THE Lookup_Engine SHALL complete lookups without invoking the AI_Engine.
11. THE Lookup_Engine SHALL be free of Flutter widget and navigation dependencies.
12. WHEN the Knowledge_Database contains 100,000 Lexemes, THE Lookup_Engine SHALL return a lookup result within 50 ms at the 95th percentile on the benchmark reference device.
13. IF the Knowledge_Database contains a number of Lexemes other than 100,000, THEN THE Platform SHALL treat the latency target of criterion 12 as not applicable, so that a lookup result slower than 50 ms at the 95th percentile with 100,001 Lexemes is not a violation.

### Requirement 7: Lookup Session and Bottom Sheet Model

**User Story:** As a learner, I want one lookup sheet that updates as I tap further words, with back navigation, so that nested lookups do not pile up as modals.

#### Acceptance Criteria

1. WHEN a full dictionary page is open and a Token is tapped, THE Lookup_Engine SHALL start a Lookup_Session with one entry for that Token.
2. WHEN a Token is tapped inside an open Lookup_Session, THE Lookup_Engine SHALL push a new entry onto the same Lookup_Session.
3. WHEN back navigation is requested and the Lookup_Session has more than one entry, THE Lookup_Engine SHALL remove the top entry and restore the previous entry with its Lookup_Context.
4. WHEN back navigation is requested and the Lookup_Session has exactly one entry, THE Lookup_Engine SHALL end the Lookup_Session.
5. WHEN the open-in-full-page action is requested, THE Lookup_Engine SHALL emit a navigation intent that contains the Stable_Identifier of the selected entry and SHALL end the Lookup_Session.
6. THE Lookup_Engine SHALL maintain at most one active Lookup_Session per dictionary page.
7. THE Reference_Client SHALL display each Lookup_Session in one bottom sheet and SHALL NOT open a second bottom sheet or modal while a Lookup_Session is active.
8. WHEN a lookup result is ambiguous, THE Lookup_Engine SHALL include in the Lookup_Session entry the candidate list and the selected candidate.
9. FOR ALL sequences of N push operations followed by N back operations, THE Lookup_Session SHALL return to its initial state (round-trip property).

### Requirement 8: Lookup History

**User Story:** As a user, I want a history of my lookups, so that I can return to words I looked up earlier.

#### Acceptance Criteria

1. WHEN a lookup completes with a result, THE Learning_Engine SHALL append an entry to the Lookup_History in the User_Database containing the Stable_Identifier, the query text, the Lookup_Context, and a timestamp.
2. THE Learning_Engine SHALL return the Lookup_History ordered by timestamp, newest first.
3. WHEN the user deletes a history entry, THE Learning_Engine SHALL remove that entry from the User_Database.
4. WHEN the user clears the Lookup_History, THE Learning_Engine SHALL remove all history entries from the User_Database.
5. WHERE the user disables history recording, THE Learning_Engine SHALL record no new Lookup_History entries.
6. THE Lookup_History SHALL store entries only in the User_Database.

### Requirement 9: Text-to-Speech

**User Story:** As a learner, I want to hear words and sentences spoken, so that I can learn pronunciation without extra setup or network access.

#### Acceptance Criteria

1. THE TTS_Service SHALL provide a native OS TTS provider that requires no network connection.
2. WHEN speech is requested for a word or sentence, THE TTS_Service SHALL select a provider in the order: local audio asset, enabled optional provider, native OS provider.
3. IF the selected provider fails or is unavailable, THEN THE TTS_Service SHALL fall back to the native OS provider.
4. IF no voice exists on the device for the requested Language_Code, THEN THE TTS_Service SHALL return an error that names the Language_Code.
5. THE TTS_Service SHALL accept a Language_Code, an optional voice identifier, and a speech rate as parameters of a speak request.
6. THE TTS_Service SHALL list the voices available for a given Language_Code.
7. THE TTS_Service SHALL support playback of a single word and of a full sentence.
8. WHERE the user enables a cloud TTS provider, THE TTS_Service SHALL send text to that provider only after the user has granted explicit consent for cloud processing.
9. THE TTS_Service SHALL be independent of the ASR_Service and the Pronunciation_Assessor.

### Requirement 10: Speech Recognition Boundary

**User Story:** As an architect, I want ASR and pronunciation assessment defined as separate capabilities, so that a transcription is never presented as a pronunciation score.

#### Acceptance Criteria

1. THE Speech_Engine SHALL define the ASR_Service and the Pronunciation_Assessor as separate interfaces in separate packages or modules.
2. THE ASR_Service interface SHALL define operations for microphone input, word recognition, sentence transcription, and language selection.
3. THE ASR_Service SHALL return transcription results that contain text and the Language_Code and SHALL NOT return pronunciation scores.
4. THE Pronunciation_Assessor interface SHALL define result fields for phoneme, vowel and consonant, syllable, word stress, sentence stress, rhythm, intonation, and fluency.
5. THE Pronunciation_Assessor SHALL NOT compute any score from ASR confidence values alone.
6. WHERE no Pronunciation_Assessor implementation is registered, THE SDK SHALL report the pronunciation assessment Capability as unavailable.
7. THE MVP SHALL ship the ASR_Service and Pronunciation_Assessor as interfaces only, without a production implementation of the Pronunciation_Assessor.

### Requirement 11: Speech Privacy

**User Story:** As a user, I want control over my voice data, so that recordings stay private unless I decide otherwise.

#### Acceptance Criteria

1. THE Speech_Engine SHALL discard microphone audio after processing completes by default.
2. WHERE the user enables recording retention, THE Speech_Engine SHALL store recordings only on the local device and SHALL allow the user to delete each recording.
3. THE Speech_Engine SHALL prefer an on-device provider over a cloud provider when both support the requested Language_Code.
4. IF a request would send audio or text to a cloud provider and the user has not granted consent for that provider, THEN THE Speech_Engine SHALL reject the request and send no data.
5. THE Speech_Engine SHALL record each consent grant and withdrawal in the User_Database with a timestamp and the provider name.
6. WHEN the on-device ASR provider does not support the requested Language_Code, the cloud ASR provider supports the requested Language_Code, and the user has granted consent for the cloud ASR provider, THE Speech_Engine SHALL fall back to the cloud ASR provider.
7. IF the on-device ASR provider does not support the requested Language_Code and either the cloud ASR provider does not support the Language_Code or the user has not granted consent for the cloud ASR provider, THEN THE Speech_Engine SHALL reject the request and send no data.

### Requirement 12: Saved Vocabulary and Collections

**User Story:** As a learner, I want to save word senses into collections, so that I can organise what I want to study.

#### Acceptance Criteria

1. WHEN the user saves a WordSense, THE Learning_Engine SHALL create a Saved_Vocabulary_Item in the User_Database that references the WordSense by Stable_Identifier.
2. THE Learning_Engine SHALL save vocabulary at WordSense level, so that two senses of the same Lexeme can be saved independently.
3. WHEN the user saves a WordSense that is already saved, THE Learning_Engine SHALL keep a single Saved_Vocabulary_Item for that WordSense.
4. THE Learning_Engine SHALL allow the user to create, rename, and delete Collections.
5. THE Learning_Engine SHALL allow a Saved_Vocabulary_Item to belong to zero or more Collections.
6. WHEN the user deletes a Collection, THE Learning_Engine SHALL keep the Saved_Vocabulary_Items that belonged to the Collection.
7. THE Learning_Engine SHALL allow the user to attach tags and a free-text note to a Saved_Vocabulary_Item.
8. WHEN a Saved_Vocabulary_Item is created, THE Learning_Engine SHALL store a snapshot of the headword and the definition text.
9. WHEN the user removes a Saved_Vocabulary_Item, THE Learning_Engine SHALL remove its Collection memberships, tags, and note, and SHALL remove its flashcard.
10. THE Learning_Engine SHALL export the User_Database content to a single backup file and restore it from that file.
11. FOR ALL valid User_Database contents, exporting then restoring SHALL produce equivalent content (round-trip property).
12. THE Learning_Engine SHALL contain no references to the Knowledge_Database schema.
13. WHEN the user removes a Saved_Vocabulary_Item, THE Learning_Engine SHALL permanently delete its flashcard from the User_Database and SHALL NOT archive the flashcard.

### Requirement 13: Flashcards and Spaced Repetition (Foundation)

**User Story:** As a learner, I want to review saved words on a schedule, so that I retain vocabulary.

#### Acceptance Criteria

1. WHERE flashcards are enabled for a Saved_Vocabulary_Item, THE Learning_Engine SHALL create a flashcard with front and back content derived from the WordSense.
2. THE SRS_Scheduler SHALL compute the next review time from the previous review state and a review rating.
3. WHEN a review rating is submitted, THE SRS_Scheduler SHALL store the new review state and the next review time in the User_Database.
4. THE Learning_Engine SHALL return the flashcards whose next review time is not later than a supplied current time.
5. THE SRS_Scheduler SHALL accept the current time as an input parameter.
6. WHEN a higher rating than the previous review is submitted for the same flashcard state, THE SRS_Scheduler SHALL schedule the next review no earlier than the next review time produced by the lower rating.
7. THE Learning_Engine SHALL expose an operation that starts a review session and returns the due flashcards without Flutter dependencies.
8. THE Learning_Engine SHALL store every review outcome in the review history of the User_Database.
9. WHEN a review session is started, THE Learning_Engine SHALL mark the review session as started and track the started review session as a distinct state.

### Requirement 14: AI Language Engine Boundaries

**User Story:** As a product owner, I want AI to be optional and clearly separated from authoritative data, so that the dictionary remains trustworthy and works offline.

#### Acceptance Criteria

1. THE SDK SHALL provide search, interactive lookup, native TTS, saved vocabulary, and collections without the AI_Engine being registered.
2. THE AI_Engine SHALL define an AI_Provider_Adapter interface through which each provider or local model is accessed.
3. WHEN the AI_Engine returns content, THE AI_Engine SHALL mark the content with Content_Origin AI-generated, the provider name, the model identifier, a timestamp, and Verification_Status unverified.
4. THE AI_Engine SHALL validate each provider response against a declared structured output schema before returning it.
5. IF a provider response fails schema validation, THEN THE AI_Engine SHALL return a validation error and no content.
6. THE AI_Engine SHALL NOT write AI-generated content into authoritative Knowledge_Database records.
7. THE SDK SHALL expose AI-generated content as a distinct type from authoritative dictionary content.
8. IF the AI_Engine is unavailable or the device is offline, THEN THE SDK SHALL return a capability-unavailable result and leave all non-AI operations unaffected.
9. IF a request would send user text to a cloud AI provider and the user has not granted consent, THEN THE AI_Engine SHALL reject the request and send no data.
10. THE MVP SHALL ship the AI_Engine as interfaces and a provider-adapter contract only, without production AI features.

### Requirement 15: Grammar and Media Integration Points

**User Story:** As an architect, I want grammar and media knowledge reserved as independent domains with links to lexical data, so that later phases add them without reworking the lexical model.

#### Acceptance Criteria

1. THE Knowledge_Database schema SHALL reserve link tables that associate a WordSense with grammar rules and grammar patterns by Stable_Identifier.
2. THE Knowledge_Database schema SHALL reserve link tables that associate a Lexeme, WordSense, or grammar topic with MediaAsset records by Stable_Identifier.
3. THE Platform SHALL define the grammar domain as a package separate from the dictionary lexical domain.
4. THE Platform SHALL store for every MediaAsset a media type, license identifier, attribution text, and source reference.
5. THE Lexicon_Core SHALL treat media as optional for every Lexeme and WordSense.
6. THE MVP SHALL deliver no grammar curriculum, no grammar lessons, and no grammar exercises.
7. THE Platform SHALL document the grammar integration design, including the example of a word linked to a pattern such as "interested in" followed by a noun or gerund.

### Requirement 16: SDK and Package Boundaries

**User Story:** As a developer of a Consuming_App, I want one stable SDK and a clear package structure, so that my application does not depend on internal storage details.

#### Acceptance Criteria

1. THE SDK SHALL expose repository, search, lookup, speech, and learning interfaces defined in terms of Lexicon_Core types.
2. THE SDK SHALL NOT expose Drift types, SQL, table names, or database file layouts in its public API.
3. THE SDK SHALL provide a single entry point that composes the registered Capabilities.
4. WHEN a Consuming_App queries the SDK for a Capability, THE SDK SHALL return whether the Capability is available.
5. THE Platform SHALL define a package dependency direction in which Lexicon_Core depends on no other Platform package.
6. THE Platform SHALL contain no cyclic dependencies between packages.
7. THE Platform SHALL contain no dependency on any Consuming_App, including LifeFlow.
8. THE Platform SHALL verify the package dependency direction by an automated check that fails the build on a violation.
9. THE Lexicon_Core, Lexicon_Search, Lookup_Engine, and Learning_Engine packages SHALL contain no Flutter UI dependencies.
10. THE Platform SHALL document the public interface of each package and the semantic versioning policy for the SDK.

### Requirement 17: Reference Client

**User Story:** As a reviewer, I want a minimal demo client, so that I can see the Platform work end to end without a complete dictionary product.

#### Acceptance Criteria

1. THE Reference_Client SHALL consume the Platform only through the SDK.
2. THE Reference_Client SHALL provide a search screen, a Lexeme detail screen showing WordSenses with translations, examples, pronunciation, and attribution, and a Lookup bottom sheet.
3. THE Reference_Client SHALL provide actions to play native TTS, save a WordSense to a Collection, and view the Lookup_History.
4. WHILE the device has no network connection, THE Reference_Client SHALL perform search, lookup, TTS with a native voice, save, and history operations.
5. THE Reference_Client SHALL show the source and license of the displayed record.
6. WHILE the device has no network connection, THE Reference_Client SHALL limit search and lookup to content previously cached or downloaded on the device, including the installed Dataset_Release.
7. WHILE the device has no network connection and a queried record is absent from the content cached or downloaded on the device, THE Reference_Client SHALL return no result for that record.

### Requirement 18: Quality, Testing, and Diagnostics

**User Story:** As a maintainer, I want automated evidence for each requirement, so that completion claims are verifiable.

#### Acceptance Criteria

1. THE Platform SHALL include automated unit tests for Lexicon_Core, Lexicon_Search, Lookup_Engine, and Learning_Engine.
2. THE Platform SHALL include integration tests for the Lexicon_Data repositories against real SQLite databases.
3. THE Platform SHALL include import tests that run the Import_Pipeline on a fixture dataset and assert the resulting Dataset_Release content and provenance.
4. THE Platform SHALL include search tests for exact, prefix, fuzzy, translation, definition, diacritic-insensitive, and multiword queries.
5. THE Platform SHALL include interactive lookup tests for tokenisation, ambiguity, lemma resolution, multiword preference, and Lookup_Session push and back behaviour.
6. THE Platform SHALL include offline tests that run core operations with network access disabled.
7. THE Platform SHALL include migration tests that upgrade a User_Database from each prior schema version while retaining all rows.
8. THE Platform SHALL include a test that replaces the Knowledge_Database with a newer Dataset_Release and asserts that all User_Database records remain intact.
9. THE Platform SHALL include benchmarks for search, lookup, and import, and SHALL record results with the device and dataset size.
10. THE Platform SHALL return typed error results, not unhandled exceptions, from public SDK operations.
11. THE Platform SHALL provide a logging interface that records diagnostic events and SHALL NOT log user notes, recordings, or text sent for cloud processing.
12. THE Platform SHALL pass the full automated test suite in continuous integration before a phase is reported complete.

### Requirement 19: Documentation and Phase Gates

**User Story:** As a reviewer, I want documentation and review gates before large-scale implementation, so that major decisions are explicit and approved.

#### Acceptance Criteria

1. THE Platform SHALL provide documentation under `docs/` covering vision, requirements, architecture, domain model, data architecture, database schema, package architecture, SDK design, data sources and licensing, data import pipeline, interactive lookup, speech engine, learning engine, AI engine, security and privacy, performance strategy, roadmap, and implementation status.
2. THE Platform SHALL record each architecture decision as an ADR under `docs/adr` containing context, options considered, decision, and consequences.
3. THE Platform SHALL provide implementation planning documents under `docs/planning` in which each task states identifier, objective, scope, dependencies, deliverables, acceptance criteria, tests, risks, and definition of done.
4. THE Platform SHALL group planned tasks into Foundation, MVP, Post-MVP, and Future categories.
5. THE Platform SHALL document an evaluation of SQLite and Drift covering size, full-text search, indexing, migrations, offline performance, import performance, cross-platform support, concurrency, and versioning.
6. THE Platform SHALL present decisions that materially affect architecture, compatibility, data integrity, licensing, or product direction for explicit user approval before implementation of those decisions.
7. WHEN the architecture review gate is reached, THE Platform SHALL halt large-scale implementation until the user approves.
8. THE Platform SHALL maintain an implementation status document that cites test evidence for every item reported as complete.
9. WHEN the architecture review gate is reached, THE Platform SHALL halt large-scale implementation even if the user approved the gate in advance.

### Requirement 20: Extensibility Constraints

**User Story:** As an architect, I want extension points for new languages and deferred features, so that later phases add capabilities without unrelated core changes.

#### Acceptance Criteria

1. WHEN a new Language is added through data, THE Platform SHALL support it without changes to Lexicon_Core entities.
2. WHERE a language needs a specific tokenizer or normaliser, THE Platform SHALL load it through a per-language strategy interface registered by Language_Code.
3. WHERE no per-language strategy is registered for a Language_Code, THE Platform SHALL use a default Unicode-based strategy.
4. THE Platform SHALL add new Import_Adapters without changes to the Import_Pipeline stages.
5. THE Platform SHALL add new TTS, ASR, and AI providers without changes to the interfaces of the Lookup_Engine or Learning_Engine.
6. THE User_Database schema SHALL carry stable record identifiers and last-modified timestamps on every writable entity to allow a later sync feature.
7. THE Platform SHALL store learning progress per skill (vocabulary, grammar, listening, reading, speaking, pronunciation, writing) with CEFR_Level as an optional advisory attribute.
8. THE Platform SHALL keep the Platform packages free of any microservice or backend dependency in the MVP.
