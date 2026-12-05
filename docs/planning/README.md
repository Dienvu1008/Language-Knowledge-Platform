# Implementation Planning

Each planned task states: identifier, objective, scope, dependencies, deliverables, acceptance criteria, tests, risks, and definition of done. Tasks are grouped into four categories.

| Category | File | Contents |
|---|---|---|
| Foundation | [foundation.md](foundation.md) | Workspace, layering check, CI, documentation, architecture review gate |
| MVP | [mvp.md](mvp.md) | Core, data, import, search, lookup, learning, speech, AI interfaces, SDK, reference client |
| Post-MVP | [post-mvp.md](post-mvp.md) | Additional adapters, cloud providers, FSRS, sync |
| Future | [future.md](future.md) | Grammar, media, pronunciation assessor, new language pairs |

## Conventions

- Identifiers in Foundation and MVP match the task numbers in `.kiro/specs/language-knowledge-platform/tasks.md`. Post-MVP and Future identifiers use the prefixes `PM-` and `FU-`.
- "Requirements" in a task refer to the numbered requirements in `docs/requirements.md` and the spec's `requirements.md`.
- Property tests use `package:glados` with at least 100 iterations and carry the comment `// Feature: language-knowledge-platform, Property N: <title>`.
- **Definition of done (applies to every task)**: code analyzes cleanly (`dart analyze`), the layering check passes, the task's tests pass in CI, no network is required for offline capabilities, and the item is recorded with test evidence in [../implementation-status.md](../implementation-status.md).
- **Architecture review gate**: no MVP task starts until the user gives explicit approval at the gate (Requirement 19.6, 19.7, 19.9).
