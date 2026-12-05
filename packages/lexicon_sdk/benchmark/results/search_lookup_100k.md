# Search, autocomplete and lookup benchmark

- Date (UTC): 2026-12-05T03:53:00.320961Z
- Device: Dienvu; windows ("Windows 11 Pro" 10.0 (Build 26300)); Intel64 Family 6 Model 151 Stepping 2, GenuineIntel; 12 logical processors; Dart 3.13.2
- Dataset size: 100000 Lexemes

| Benchmark | n | mean ms | p50 ms | p95 ms | p99 ms | max ms | target p95 | result |
|---|---|---|---|---|---|---|---|---|
| search (exact/prefix/fuzzy/translation) | 1273 | 6.276 | 5.499 | 13.503 | 14.685 | 25.725 | 100 ms | met |
| autocomplete (1-4 char prefixes) | 1596 | 5.013 | 2.045 | 20.502 | 22.167 | 36.863 | 100 ms | met |
| lookup (lookupToken) | 34846 | 0.228 | 0.217 | 0.294 | 0.445 | 2.187 | 50 ms | met |

Fixture: 100000 English Lexemes, one WordSense and one vi Translation each, with FTS and trigram rows. Database file read-only, warm OS cache, single isolate, in-process (no UI). Targets: Requirements 5.12 (autocomplete/search 100 ms p95) and 6.12 (lookup 50 ms p95).
