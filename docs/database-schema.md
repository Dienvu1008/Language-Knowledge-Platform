# Database Schema

## Knowledge_Database (read-only at runtime)

```mermaid
erDiagram
    LANGUAGE { string code PK
        string name }
    LEXEME { string stable_id PK
        string lemma
        string folded_lemma
        string language_code FK
        string part_of_speech
        string source_record_id FK }
    LEXEME_FORM { string stable_id PK
        string lexeme_id FK
        string form_text
        string kind }
    WORD_SENSE { string stable_id PK
        string lexeme_id FK
        string definition_text
        string definition_language_code FK
        int sense_order
        string source_record_id FK }
    TRANSLATION { string stable_id PK
        string word_sense_id FK "nullable"
        string lexeme_id FK "nullable"
        bool sense_unknown
        string target_text
        string folded_target_text
        string target_language_code FK
        string source_record_id FK }
    PRONUNCIATION { string stable_id PK
        string lexeme_id FK "nullable"
        string lexeme_form_id FK "nullable"
        string ipa
        string region
        string audio_asset_ref
        string source_record_id FK }
    EXAMPLE_SENTENCE { string stable_id PK
        string word_sense_id FK "nullable"
        string lexeme_id FK "nullable"
        string text
        string language_code FK
        string source_record_id FK }
    WORD_RELATION { string stable_id PK
        string from_lexeme_id FK
        string to_lexeme_id FK
        string relation_type
        string source_record_id FK }
    SOURCE_RECORD { string id PK
        string source_name
        string license_id
        string attribution_text
        string language_code
        datetime import_timestamp
        string dataset_version
        string verification_status
        string content_origin
        json update_history }
    GRAMMAR_LINK { string word_sense_id FK
        string grammar_rule_id }
    MEDIA_LINK { string entity_stable_id FK
        string media_asset_id FK }
    MEDIA_ASSET { string id PK
        string media_type
        string license_id
        string attribution_text
        string source_reference }
    DATASET_RELEASE { string version PK
        string checksum
        datetime published_at }
    ID_REMAP { string old_stable_id PK
        string new_stable_id
        string dataset_release_version FK }

    LEXEME ||--o{ LEXEME_FORM : has
    LEXEME ||--o{ WORD_SENSE : has
    WORD_SENSE ||--o{ TRANSLATION : "maps to (sense known)"
    LEXEME ||--o{ TRANSLATION : "maps to (sense unknown)"
    LEXEME ||--o{ PRONUNCIATION : has
    WORD_SENSE ||--o{ EXAMPLE_SENTENCE : illustrates
    LEXEME ||--o{ WORD_RELATION : "from/to"
    LEXEME }o--|| LANGUAGE : in
    LEXEME ||--|| SOURCE_RECORD : provenance
    WORD_SENSE ||--|| SOURCE_RECORD : provenance
    WORD_SENSE ||--o{ GRAMMAR_LINK : "reserved"
    MEDIA_LINK }o--|| MEDIA_ASSET : references
```

Format 2 (PM-1, [ADR 0008](adr/0008-tatoeba-example-sentences.md)) adds two tables. Older releases (format 1) lack them, and readers detect them by name:
- `example_link (example_id FK example_sentence, lexeme_id FK lexeme, rank)`, primary key `(lexeme_id, example_id)`. It links corpus sentences (Tatoeba), which have neither `word_sense_id` nor `lexeme_id`, to lexemes many-to-many. `rank` orders a lexeme's sentences.
- `example_translation (example_id FK, translation_example_id FK)`. Both ends are `example_sentence` rows, so a translation keeps its own text, language and source record.

The manifest records `formatVersion` (2). The file's `user_version` (Drift `schemaVersion`) stays 1, so every SDK opens every release read-only without a migration.

Format 3 (language packs, [ADR 0009](adr/0009-language-packs.md)) adds `pack_info (pack_id PK, pack_version, language_code, tier, depends_on, source_release, format_version)`. `depends_on` is a JSON array of Pack_Ids. A pack written by `split_release` has exactly one row, whose `pack_id` is `<language_code>-<tier>` and whose tier is `core`, `ext` or `full`. A full release has the table empty. Files without a row open as the pack `legacy`. `KnowledgeDatabase.formatVersion` is 3, and `user_version` stays 1. Each pack has its own FTS and trigram tables, built from its own rows.

FTS5 virtual tables, built once at import time as part of Publish (no runtime triggers because the database is read-only): `lexeme_fts(lemma, folded_lemma)`, `translation_fts(text, folded_text)`, `definition_fts(text)`, and `lemma_trigram` for fuzzy candidate lookup.

Notes:
- Every authoritative entity has `source_record_id` pointing into `SOURCE_RECORD`. `update_history` is a JSON list of `{datasetVersion, changeSummary, timestamp}` appended per release that changes the record.
- `TRANSLATION` uses nullable `word_sense_id`/`lexeme_id` plus `sense_unknown` for both linking modes in one table.
- `GRAMMAR_LINK` and `MEDIA_LINK` are reserved with no grammar curriculum tables in the MVP, so later packages can populate them without `ALTER TABLE` on `WORD_SENSE` or `LEXEME`.
- `ID_REMAP` ships inside a Dataset_Release and is consumed at install time.

## User_Database (read-write)

```mermaid
erDiagram
    SAVED_VOCABULARY_ITEM { string id PK
        string word_sense_stable_id
        string headword_snapshot
        string definition_snapshot
        bool is_orphaned
        datetime created_at
        datetime last_modified }
    COLLECTION { string id PK
        string name
        datetime created_at
        datetime last_modified }
    COLLECTION_MEMBERSHIP { string saved_item_id FK
        string collection_id FK }
    TAG { string saved_item_id FK
        string tag_text }
    NOTE { string saved_item_id FK
        string text }
    FLASHCARD { string id PK
        string saved_item_id FK
        string front
        string back
        string algorithm_state_json
        datetime next_review_time
        datetime last_modified }
    REVIEW_HISTORY { string id PK
        string flashcard_id FK
        int rating
        datetime reviewed_at
        datetime previous_next_review_time
        datetime new_next_review_time }
    REVIEW_SESSION { string id PK
        datetime started_at
        datetime ended_at
        string state }
    LOOKUP_HISTORY_ENTRY { string id PK
        string word_sense_stable_id
        string query_text
        string lookup_context_json
        datetime looked_up_at }
    CONSENT_GRANT { string provider_name PK
        bool granted
        datetime recorded_at }
    USER_PREFERENCE { string key PK
        string value_json }
    SKILL_PROGRESS { string skill PK
        string cefr_level
        string progress_json
        datetime last_modified }

    SAVED_VOCABULARY_ITEM ||--o{ COLLECTION_MEMBERSHIP : "belongs to"
    COLLECTION ||--o{ COLLECTION_MEMBERSHIP : contains
    SAVED_VOCABULARY_ITEM ||--o{ TAG : has
    SAVED_VOCABULARY_ITEM ||--o| NOTE : has
    SAVED_VOCABULARY_ITEM ||--o| FLASHCARD : has
    FLASHCARD ||--o{ REVIEW_HISTORY : logs
```

Notes:
- Every writable entity has its own `id` (independent of Knowledge_Database ids) and `last_modified`, to allow later sync.
- `word_sense_stable_id` is plain text, not a foreign key (separate files).
- `FLASHCARD.algorithm_state_json` is opaque JSON with an `algorithm` discriminator, so swapping `SrsAlgorithm` needs no migration of existing rows.
- `REVIEW_SESSION.state` (`started` or `ended`) is an explicit column rather than inferred from `ended_at`.
- Removing a Saved_Vocabulary_Item hard-deletes its flashcard. There is no archive column.

### Private user dictionary (schema version 2)

See [ADR 0011](adr/0011-user-dictionary.md).

```mermaid
erDiagram
    USER_ENTRY { string id PK
        string lemma
        string folded_lemma
        string language_code
        string part_of_speech
        datetime created_at
        datetime last_modified }
    USER_SENSE { string id PK
        string lexeme_id
        string host_headword_snapshot
        string host_language_code
        string definition_text
        string definition_language_code
        int sense_order
        datetime created_at
        datetime last_modified }
    USER_TRANSLATION { string id PK
        string word_sense_id
        string target_text
        string folded_target_text
        string target_language_code
        datetime created_at
        datetime last_modified }
    USER_EXAMPLE { string id PK
        string word_sense_id FK
        string sentence_text
        string language_code
        datetime created_at
        datetime last_modified }

    USER_ENTRY ||--o{ USER_SENSE : "has (or a dataset Lexeme)"
    USER_SENSE ||--o{ USER_TRANSLATION : "has (or a dataset WordSense)"
    USER_SENSE ||--o{ USER_EXAMPLE : has
```

- Ids are `u-` + UUID v4, so they never equal a dataset Stable_Identifier.
- `user_sense.lexeme_id` is a `user_entry` id or a dataset Lexeme id, and `user_translation.word_sense_id` a `user_sense` id or a dataset WordSense id. They are plain text (no foreign key into the Knowledge_Database). `host_headword_snapshot` keeps the dataset headword for display while its pack is not installed.
- `folded_*` columns use the Knowledge_Database's Diacritic_Folding, for search.
- There is no `source_record` row; provenance is built from the record.
- Version 1 files are upgraded by `userMigrationSteps` (tables and indexes added, no row changed).
