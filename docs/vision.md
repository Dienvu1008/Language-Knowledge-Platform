# Vision

The Language Knowledge Platform (LKP) is a reusable, offline-first foundation for language-learning products. It provides structured lexical knowledge (languages, lexemes, word senses, translations, pronunciations, examples, relations) with provenance, plus search, interactive lookup, speech, saved vocabulary and spaced repetition, through one stable SDK.

## Goals
- One shared lexical model usable by a dictionary app, a language-learning app, and the LifeFlow language package, none of which the Platform depends on.
- Local-first: search, lookup, native TTS, save and history work with no network.
- Trustworthy data: every record carries source, license, attribution and verification status. AI output never becomes authoritative data.
- Language-agnostic core. The first Dataset_Release is English–Vietnamese; a new language pair is data and configuration, not a core change.
- Replaceable parts: SRS algorithm, speech providers, AI providers and import adapters sit behind interfaces.

## Non-goals (MVP)
- No grammar curriculum, lessons or exercises (link tables are reserved only).
- No production AI features or pronunciation assessor (interfaces and contracts only).
- No backend service and no sync (records carry `id` and `last_modified` so sync can be added later).
- No complete dictionary product. The Reference_Client is a minimal demo.

## Success criteria
Each requirement in [requirements.md](requirements.md) has automated test evidence, tracked in the implementation status document, and the full suite passes in CI before a phase is reported complete.
