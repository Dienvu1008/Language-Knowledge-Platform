# Device benchmark (Reference_Client)

- Date (UTC): 2026-12-21T08:52:22.027809Z
- Device: Galaxy Note10+ SM-N975F Android 12
- OS: android (SP1A.210812.016.N975FXXS9HWHB); 8 processors; Dart 3.13.2

| Operation | Language | n | mean ms | p50 ms | p95 ms | p99 ms | max ms | target p95 | result |
|---|---|---|---|---|---|---|---|---|---|
| search | en | 300 | 22.5 | 15.7 | 57.2 | 65.7 | 69.3 | 100 ms | met |
| autocomplete | en | 30 | 2.5 | 2.6 | 3.5 | 3.5 | 3.5 | 100 ms | met |
| lookup | en | 42 | 10.2 | 9.0 | 20.1 | 21.0 | 21.0 | 50 ms | met |
| search | vi | 270 | 12.4 | 10.6 | 27.9 | 39.7 | 40.3 | 100 ms | met |
| autocomplete | vi | 30 | 2.2 | 2.4 | 3.1 | 3.2 | 3.2 | 100 ms | met |
| lookup | vi | 36 | 7.0 | 7.0 | 12.1 | 13.5 | 13.5 | 50 ms | met |
| search | de | 276 | 35.3 | 33.5 | 71.6 | 76.7 | 79.0 | 100 ms | met |
| autocomplete | de | 30 | 2.4 | 2.5 | 3.0 | 3.9 | 3.9 | 100 ms | met |
| lookup | de | 48 | 16.4 | 14.7 | 51.9 | 57.1 | 57.1 | 50 ms | MISSED |
| search | zh | 300 | 5.7 | 5.0 | 10.7 | 16.6 | 20.8 | 100 ms | met |
| autocomplete | zh | 30 | 1.5 | 1.2 | 2.5 | 2.7 | 2.7 | 100 ms | met |
| lookup | zh | 36 | 15.5 | 15.4 | 23.6 | 25.1 | 25.1 | 50 ms | met |

Slowest inputs (max ms):
- search en: "interest" 69.3, "interact" 65.7, "be" 63.6
- autocomplete en: "h" 3.5, "ho" 3.5, "wa" 3.2
- lookup en: "I" 21.0, "She" 18.9, "in" 16.2
- search vi: "C" 40.3, "N" 39.0, "c" 36.9
- autocomplete vi: "n" 3.2, "nh" 3.0, "h" 2.7
- lookup vi: "với" 13.5, "và" 10.7, "Tôi" 10.0
- search de: "Scheu" 79.0, "Schuft" 74.6, "Schau" 73.5
- autocomplete de: "ge" 3.9, "h" 3.0, "ver" 2.9
- lookup de: "mit" 57.1, "Das" 20.9, "Kindern" 18.5
- search zh: "大" 20.8, "中" 16.6, "水" 14.8
- autocomplete zh: "大" 2.7, "人" 2.5, "中" 2.2
- lookup zh: "家里" 25.1, "中文" 19.7, "吃饭" 19.6

Search inputs: the completions of 10 prefixes per language; lookup: every word of 2 sentences. One warm-up pass, then the measured passes; the app in the foreground, in process, through the public SDK.

Packs: the 16 packs of 2026.12.18 (2.9 GB) in `/sdcard/Android/data/.../files/packs`, opened with `openBundledPacks`; release APK.

History on this device (search p95 en / de; slowest; lookup de p95):
- First run: 429.0 / 396.6 ms (MISSED); "the" 758.9 ms; 65 ms. The spelling-suggestion step of the ext packs scanned every lexeme of the language (`lexicon_search/tool/search_profile.dart`).
- Trigram `CROSS JOIN`: 62.2 / 73.6 ms; "the" 386.9 ms (ranking all definition matches); 61.7 ms ("mit", 86 empty `media_link` reads).
- This run: unranked definition candidates above 5,000 matches with a `CROSS JOIN`, `media_link` read once per pack.
