# Import benchmark

- Date (UTC): 2026-12-05T03:55:23.545820Z
- Device: Dienvu; windows ("Windows 11 Pro" 10.0 (Build 26300)); Intel64 Family 6 Model 151 Stepping 2, GenuineIntel; 12 logical processors; Dart 3.13.2
- Dataset size: 100000 Lexemes (300000 pipeline records: 1 WordSense and 1 Translation per Lexeme)
- Output Knowledge_Database: 155.4 MiB

| Benchmark | runs | run times (s) | p95 s | target |
|---|---|---|---|---|
| import (full pipeline run) | 3 | 38.1, 39.1, 41.0 | 41.0 | none defined |

Includes Source, Import, Normalize, Validate, Enrich, Quality Review and Publish (database, FTS and trigram tables, manifest, checksum, VACUUM). Generated in-memory input, no file parsing.
