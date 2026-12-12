# Search, autocomplete and lookup with a user dictionary

- Date (UTC): 2026-12-12T02:32:37.277987Z
- Device: Dienvu; windows ("Windows 11 Pro" 10.0 (Build 22631)); Intel64 Family 6 Model 60 Stepping 3, GenuineIntel; 8 logical processors; Dart 3.13.2
- Dataset size: 100000 Lexemes

| Benchmark | n | mean ms | p50 ms | p95 ms | p99 ms | max ms | target p95 | result |
|---|---|---|---|---|---|---|---|---|
| search with user dictionary | 336 | 23.826 | 20.682 | 44.730 | 47.780 | 52.717 | 100 ms | met |
| autocomplete with user dictionary | 1442 | 5.553 | 0.922 | 20.392 | 21.995 | 25.696 | 100 ms | met |
| lookup with user dictionary | 12851 | 0.620 | 0.643 | 0.886 | 1.159 | 7.214 | 50 ms | met |

Fixture: 100000 English Lexemes in one pack plus 10000 User_Entries (one sense and one vi translation each) in a file User_Database. Searches mix pack headwords, user headwords and prefixes, user translations and user definitions; lookups mix pack and user words. Targets: user-dictionary Requirement 7.2 (Requirements 5.12 and 6.12).
