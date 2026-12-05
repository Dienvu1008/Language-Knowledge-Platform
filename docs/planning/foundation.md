# Foundation Tasks

Category: Foundation. Common definition of done is in [README.md](README.md); entries below add task-specific items.

## F-1.1 Workspace and package skeletons

- **Identifier**: 1.1
- **Objective**: Create the mono-repo with ten empty packages whose dependency edges match the design package graph.
- **Scope**: `lexicon_core`, `lexicon_data`, `lexicon_search`, `lexicon_interactive_text`, `learning_engine`, `speech_engine`, `ai_engine`, `import_pipeline`, `lexicon_sdk`, `reference_client`; workspace file; `analysis_options.yaml`. No feature code.
- **Dependencies**: None.
- **Deliverables**: One `pubspec.yaml` per package, workspace configuration, shared analysis options, `glados` and `test` dev dependencies.
- **Acceptance criteria**: Only allowed edges exist. `lexicon_core`, `lexicon_search`, `lexicon_interactive_text`, `learning_engine` have no Flutter dependency.
- **Tests**: Covered by the layering check (F-1.2) and its property test (F-1.3).
- **Risks**: Workspace tooling differences between melos and path dependencies; wrong edge allowed early and propagated.
- **Definition of done**: `dart pub get` resolves for every package and the layering check passes.
- **Requirements**: 16.5, 16.6, 16.7, 16.9, 1.12, 4.8, 20.8

## F-1.2 Layering check script

- **Identifier**: 1.2
- **Objective**: Enforce the package dependency direction automatically.
- **Scope**: `tool/check_layering.dart` parsing each `pubspec.yaml`, comparing to the allowed graph, detecting cycles.
- **Dependencies**: 1.1.
- **Deliverables**: The script, with non-zero exit on any violation.
- **Acceptance criteria**: Fails when a Platform package depends on a Consuming_App, when a non-UI package depends on Flutter, or when a cycle exists.
- **Tests**: Property 43 (task 1.3).
- **Risks**: Parser misses dependency forms (dev, override, git, path).
- **Definition of done**: Script passes on the current workspace and fails on a deliberately broken fixture.
- **Requirements**: 16.5, 16.6, 16.7, 16.8, 16.9

## F-1.3 Property test for dependency direction

- **Identifier**: 1.3
- **Objective**: Prove the checker reports a violation exactly when a graph is invalid.
- **Scope**: Random package graph generator and Property 43.
- **Dependencies**: 1.2.
- **Deliverables**: Glados test file for the checker.
- **Acceptance criteria**: No path out of `lexicon_core` and no cycles exactly when the graph is valid.
- **Tests**: Property 43, at least 100 iterations.
- **Risks**: Generator produces mostly invalid graphs, weakening coverage.
- **Definition of done**: Test passes in CI and status document cites it.
- **Requirements**: 16.5, 16.6

## F-1.4 Continuous integration

- **Identifier**: 1.4
- **Objective**: Run the full suite automatically so a phase cannot be reported complete on a failing build.
- **Scope**: CI workflow: bootstrap, layering check, analyze, per-package tests, benchmark smoke run.
- **Dependencies**: 1.2.
- **Deliverables**: CI configuration file.
- **Acceptance criteria**: Workflow fails if any step fails; full suite is a required check.
- **Tests**: A workflow run on the repository.
- **Risks**: Flutter and Dart-only packages need different runners; slow benchmark smoke run.
- **Definition of done**: A green CI run is linked as evidence.
- **Requirements**: 18.12, 16.8

## F-2.1 Architecture documentation and ADRs

- **Identifier**: 2.1
- **Objective**: Make major decisions explicit and reviewable before implementation.
- **Scope**: All `docs/*.md` listed in Requirement 19.1 except implementation status; ADRs for Drift/SQLite, two databases, FTS5, SM-2 behind `SrsAlgorithm`, AI adapter-only MVP, package layering.
- **Dependencies**: 1.1.
- **Deliverables**: `docs/` files and `docs/adr/`, SQLite vs Drift evaluation, five-source license assessment.
- **Acceptance criteria**: Each ADR has context, options, decision, consequences. Evaluation covers the criteria in Requirement 19.5.
- **Tests**: Review by the user at the gate.
- **Risks**: Documents drift from the code after approval.
- **Definition of done**: User approval at F-3.
- **Requirements**: 19.1, 19.2, 19.5, 4.10, 4.11, 15.7, 16.10

## F-2.2 Planning and status documents

- **Identifier**: 2.2
- **Objective**: Provide task-level plans and an evidence ledger.
- **Scope**: `docs/planning/*` and `docs/implementation-status.md` with an empty evidence table.
- **Dependencies**: 2.1.
- **Deliverables**: This directory and the status document.
- **Acceptance criteria**: Every task has all nine fields and a category. The evidence table has no completed rows yet.
- **Tests**: Review.
- **Risks**: Plans go stale; mitigated by updating on each phase.
- **Definition of done**: Files exist and are linked from `docs/README.md`.
- **Requirements**: 19.3, 19.4, 19.8

## F-3 Architecture review gate

- **Identifier**: 3
- **Objective**: Stop large-scale implementation until the user approves the architecture.
- **Scope**: Present ADRs, the Drift/SQLite evaluation, the license assessment, and the package graph.
- **Dependencies**: 1.3, 1.4, 2.2.
- **Deliverables**: A recorded user approval given at this point in the session.
- **Acceptance criteria**: Approval given earlier, in advance, or implied by "start all tasks" does not count. Requested changes return to design.
- **Tests**: None (process gate).
- **Risks**: Implementation starts without approval.
- **Definition of done**: Explicit approval recorded; task 4 may start.
- **Requirements**: 19.6, 19.7, 19.9
