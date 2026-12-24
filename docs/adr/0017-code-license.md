# ADR 0017: Apache License 2.0 for the code

Status: Accepted (decided by the user, 2026-12-24)

## Context

The repository is public but had no license, so nobody other than the owner had the right to use, copy or build the code. Quick Lookup, a separate Apache-2.0 app, depends on `lexicon_sdk` through a git dependency on a tag of this repository, and its own NOTICE could not state the terms of the code it builds on (Quick Lookup proposal L1).

## Decision

- The code and documentation of this repository are licensed under the **Apache License, Version 2.0** (`LICENSE`), copyright Dien Vu, with a `NOTICE` file.
- The license covers the code only. The dictionary packs stay under CC BY-SA 4.0 and the recordings and pictures under their own licenses ([ADR 0016](0016-share-alike-distribution.md)); the NOTICE says so.
- The license applies from the commit that adds it. Earlier commits and tags (`sdk-v0.9.0`, `sdk-v0.10.0`) were published without a license; the owner grants the same terms for them by this decision, and the next SDK tag will contain the files.

## Consequences

- Apps and contributors may use, modify and redistribute the code, with the NOTICE and the license kept; the patent grant of Apache 2.0 applies.
- Contributions are accepted under the same license (Apache 2.0 section 5).
- No legal review was made; this follows the owner's choice of the same license for Quick Lookup.