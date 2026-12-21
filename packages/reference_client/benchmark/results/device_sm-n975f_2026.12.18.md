# Device benchmark (Reference_Client)

- Date (UTC): 2026-12-21T08:10:38.131033Z
- Device: Galaxy Note10+ SM-N975F Android 12
- OS: android (SP1A.210812.016.N975FXXS9HWHB); 8 processors; Dart 3.13.2

| Operation | Language | n | mean ms | p50 ms | p95 ms | p99 ms | max ms | target p95 | result |
|---|---|---|---|---|---|---|---|---|---|
| search | en | 300 | 28.4 | 15.4 | 62.2 | 262.3 | 386.9 | 100 ms | met |
| autocomplete | en | 30 | 2.6 | 2.7 | 3.5 | 3.6 | 3.6 | 100 ms | met |
| lookup | en | 42 | 13.4 | 13.7 | 23.8 | 25.5 | 25.5 | 50 ms | met |
| search | vi | 270 | 12.0 | 10.1 | 27.0 | 39.6 | 40.7 | 100 ms | met |
| autocomplete | vi | 30 | 2.2 | 2.4 | 3.1 | 3.3 | 3.3 | 100 ms | met |
| lookup | vi | 36 | 8.3 | 8.4 | 14.5 | 16.9 | 16.9 | 50 ms | met |
| search | de | 276 | 35.9 | 33.7 | 73.6 | 89.7 | 90.0 | 100 ms | met |
| autocomplete | de | 30 | 2.4 | 2.5 | 3.2 | 3.4 | 3.4 | 100 ms | met |
| lookup | de | 48 | 19.9 | 17.5 | 61.7 | 67.2 | 67.2 | 50 ms | MISSED |
| search | zh | 300 | 5.2 | 4.4 | 9.4 | 16.0 | 21.4 | 100 ms | met |
| autocomplete | zh | 30 | 1.5 | 1.3 | 2.7 | 3.3 | 3.3 | 100 ms | met |
| lookup | zh | 36 | 21.2 | 20.3 | 33.2 | 33.6 | 33.6 | 50 ms | met |

Slowest inputs (max ms):
- search en: "the" 386.9, "in" 262.3, "that" 128.7
- autocomplete en: "h" 3.6, "ho" 3.4, "wa" 3.3
- lookup en: "in" 25.5, "I" 23.2, "She" 22.1
- search vi: "C" 40.7, "N" 38.0, "c" 37.0
- autocomplete vi: "tr" 3.3, "n" 3.1, "nh" 3.0
- lookup vi: "với" 16.9, "và" 12.1, "Tôi" 11.7
- search de: "eine" 90.0, "ein" 89.7, "Scheu" 80.0
- autocomplete de: "h" 3.4, "sch" 2.9, "ver" 2.6
- lookup de: "mit" 67.2, "Das" 24.8, "ist" 22.7
- search zh: "大" 21.4, "中" 16.0, "人" 14.1
- autocomplete zh: "大" 3.3, "人" 2.7, "中" 2.3
- lookup zh: "家里" 33.6, "中文" 32.9, "喝水" 27.2

Search inputs: the completions of 10 prefixes per language; lookup: every word of 2 sentences. One warm-up pass, then the measured passes; the app in the foreground, in process, through the public SDK.

Packs: the 16 packs of 2026.12.18 (2.9 GB) in `/sdcard/Android/data/.../files/packs`, opened with `openBundledPacks`; release APK with the trigram `CROSS JOIN` fix.

Before that fix (same device, 2026-12-21 07:33 UTC): search p95 en 429.0 ms, de 396.6 ms (both MISSED), vi 29.6 ms, zh 13.5 ms; slowest "the" 758.9 ms, "eine" 416.9 ms. The spelling-suggestion step of the ext packs scanned every lexeme of the language (`lexicon_search/tool/search_profile.dart`).
