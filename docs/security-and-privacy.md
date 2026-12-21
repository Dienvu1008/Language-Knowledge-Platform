# Security and Privacy

Every data flow and the store privacy checklist: [privacy.md](privacy.md).

## Principles
- Local-first. User data stays in the User_Database on the device. There is no Platform backend.
- The private user dictionary (entries, meanings, translations and examples the user writes) is User_Database content: it is never written into a pack, never sent to an AI or speech provider by the SDK, and is included in backups ([ADR 0011](adr/0011-user-dictionary.md)).
- Cloud features (cloud TTS, cloud ASR, AI) are opt-in per provider. Consent is stored in `consent_grants`, and a request without a grant is rejected before any data is sent.
- Recordings are not persisted by the Platform by default. Audio goes only to the provider the user consented to.
- On-device ASR is preferred over cloud when it supports the language.

## Logging
`LkpLogger` records structured events `{level, code, context}`. It must not log user notes, recordings, or text sent for cloud processing. Call sites in files that import consent or cloud-provider modules must pass a redacted summary, enforced by review and a lint rule. `LkpError.message` never includes such content.

## Data integrity
- Knowledge_Database is opened read-only.
- Dataset_Release install verifies a SHA-256 checksum and swaps atomically (`.tmp` then rename). A failed verification keeps the previous release.
- User_Database migrations run in one transaction. A failure leaves the file unchanged.
- AI content is separated by type and cannot be written to Knowledge_Database.

## Input handling
SQL goes through Drift's typed or parameterized queries. FTS5 query strings built from user input are escaped. Empty or whitespace queries return early.

## Licensing and provenance
Every record keeps license and attribution. A source without complete license documentation is rejected. See [data-sources-and-licensing.md](data-sources-and-licensing.md).

## Backup
Backups contain the full User_Database, including notes. The app should tell users this before export, and the Platform does not upload backups.
