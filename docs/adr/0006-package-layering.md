# ADR 0006: Strict package layering enforced by an automated check

Status: Accepted (approved by the user at the architecture review gate, task 3)

## Context
Consuming apps need one stable SDK. Domain logic must run without Flutter. `lexicon_core` must depend on nothing, there must be no cycles, and nothing may depend on a Consuming_App such as LifeFlow (Requirement 16).

## Options considered
1. A single package with directory conventions.
2. Multiple packages with conventions only.
3. Multiple packages with the dependency direction enforced in CI.

## Decision
Option 3. One Dart package per module, in a mono-repo workspace:
`lexicon_core` at the bottom; `lexicon_data`, `lexicon_search`, `lexicon_interactive_text`, `learning_engine`, `speech_engine`, `ai_engine`, `import_pipeline` above it; `lexicon_sdk` composing runtime packages; `reference_client` and external apps depending only on the SDK. The allowed edges are listed in [package-architecture.md](../package-architecture.md).

`tool/check_layering.dart` reads each `pubspec.yaml` `dependencies:` block, compares it to the allowed graph, detects cycles, and fails the build on a violation. `speech_engine` and `ai_engine` stay independent of `lexicon_data`, and `lexicon_data` implements the `ConsentStore` interface they define.

## Consequences
- The package graph itself enforces direction. Core, search, lookup and learning have no Flutter UI dependency, so they test under `dart test`.
- The import pipeline runs under plain `dart run`.
- More `pubspec.yaml` files and cross-package versioning. Mitigated by lockstep versioning in the mono-repo.
- Adding a new edge requires changing the allowed graph in the check, which makes layering changes visible in review.
