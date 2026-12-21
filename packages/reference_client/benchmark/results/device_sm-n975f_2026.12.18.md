# Device benchmark (Reference_Client)

- Date (UTC): 2026-12-21T07:33:50.030652Z
- Device: Galaxy Note10+ SM-N975F Android 12
- OS: android (SP1A.210812.016.N975FXXS9HWHB); 8 processors; Dart 3.13.2

| Operation | Language | n | mean ms | p50 ms | p95 ms | p99 ms | max ms | target p95 | result |
|---|---|---|---|---|---|---|---|---|---|
| search | en | 300 | 115.1 | 32.2 | 429.0 | 512.3 | 758.9 | 100 ms | MISSED |
| autocomplete | en | 30 | 2.5 | 2.6 | 3.0 | 3.5 | 3.5 | 100 ms | met |
| lookup | en | 42 | 13.0 | 13.7 | 24.8 | 26.7 | 26.7 | 50 ms | met |
| search | vi | 270 | 12.4 | 10.2 | 29.6 | 51.9 | 52.6 | 100 ms | met |
| autocomplete | vi | 30 | 2.1 | 2.4 | 2.7 | 2.7 | 2.7 | 100 ms | met |
| lookup | vi | 36 | 8.2 | 7.7 | 13.9 | 14.4 | 14.4 | 50 ms | met |
| search | de | 276 | 228.8 | 344.1 | 396.6 | 409.7 | 416.9 | 100 ms | MISSED |
| autocomplete | de | 30 | 2.3 | 2.5 | 2.7 | 2.7 | 2.7 | 100 ms | met |
| lookup | de | 48 | 19.6 | 17.5 | 64.7 | 65.4 | 65.4 | 50 ms | MISSED |
| search | zh | 300 | 11.7 | 4.6 | 13.5 | 307.9 | 314.8 | 100 ms | met |
| autocomplete | zh | 30 | 1.5 | 1.2 | 3.2 | 3.3 | 3.3 | 100 ms | met |
| lookup | zh | 36 | 21.0 | 20.1 | 32.6 | 32.9 | 32.9 | 50 ms | met |

Slowest inputs (max ms):
- search en: "the" 758.9, "that" 512.3, "interact" 471.8
- autocomplete en: "h" 3.5, "wa" 2.9, "ho" 2.9
- lookup en: "in" 26.7, "I" 23.6, "She" 20.1
- search vi: "c*c" 52.6, "N" 45.1, "C" 40.0
- autocomplete vi: "c" 2.7, "n" 2.7, "nh" 2.6
- lookup vi: "với" 14.4, "và" 12.9, "Tôi" 12.1
- search de: "eine" 416.9, "ein" 407.2, "Scheu" 404.4
- autocomplete de: "h" 2.7, "ei" 2.6, "ver" 2.6
- lookup de: "mit" 65.4, "Das" 27.2, "ist" 22.8
- search zh: "你们俩" 314.8, "你们好" 307.9, "你好吗" 32.8
- autocomplete zh: "大" 3.3, "中" 2.9, "水" 2.4
- lookup zh: "家里" 32.9, "中文" 31.1, "喝水" 27.5

Search inputs: the completions of 10 prefixes per language; lookup: every word of 2 sentences. One warm-up pass, then the measured passes; the app in the foreground, in process, through the public SDK.

Packs: the 16 packs of 2026.12.18 (2.9 GB) in `/sdcard/Android/data/.../files/packs`, opened with `openBundledPacks`; release APK, commit after task 5 (`4a42418`) plus task 6.
