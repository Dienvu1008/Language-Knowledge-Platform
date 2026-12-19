# Implementation Plan: Release readiness

Decisions R1 to R8 in `design.md` approved by the user on 2026-12-19 (R4: everything bundled).

## Tasks

- [ ] 1. Platform spike: platform folders in the Reference_Client; build with `sqlite3_flutter_libs` and with `sqlite3` 3.x; FTS5 check at start; record the choice (R6)
- [ ] 2. Licensing
  - [ ] 2.1 ADR 0016 (R1)
  - [ ] 2.2 `pack_source` in the splitter and the audio and media writers; tool to add it to existing packs (R2)
  - [ ] 2.3 `DataSource`, `sdk.dataSources`, `licenses.dart`; property RR1 (R3)
  - [ ] 2.4 Reference_Client credits screen; widget test
  - [ ] 2.5 License check of every source on its site, dated (Requirement 1.6; the user confirms)
- [ ] 3. Bundled packs: open in place from a directory and its `catalog.json`, checksum once per app version; property RR2 (a damaged pack is reported, the others open; a second start re-reads nothing); `docs/shipping-packs.md` (R4, R5)
- [ ] 4. Platforms: CI build jobs; Linux TTS unavailable; device checklist (R6)
- [ ] 5. `docs/privacy.md` and store checklist (R7)
- [ ] 6. Quality: `PackManager` tests for audio and media packs; widget tests for TTS, save, history; device benchmark screen (R8)
- [ ] 7. Release_Bundle of R4: add `pack_source` to its packs, checksums, sizes
- [ ] 8. Versioning, open gaps, implementation status; checkpoint in CI
