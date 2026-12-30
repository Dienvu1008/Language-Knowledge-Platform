# lexicon_sdk examples

Command-line examples that query the published English-Vietnamese
Dataset_Release through the public `lexicon_sdk` API.

| File | What it shows |
|---|---|
| [lexicon_sdk_example.dart](lexicon_sdk_example.dart) | The basics: open the SDK, search, autocomplete, read a full entry, look up a word in a sentence, save it to the user's vocabulary |
| [dictionary_cli.dart](dictionary_cli.dart) | An interactive dictionary for trying search quality and speed, with a `/bench` command |
| [download_release.dart](download_release.dart) | Downloads a release from GitHub, decompresses it and verifies the SHA-256 |
| [src/example_support.dart](src/example_support.dart) | Shared helpers: finding the database, printing an entry with attribution |

## 1. Get the data

From `packages/lexicon_sdk`:

```
dart run example/download_release.dart
```

This downloads `knowledge_2026.12.08.sqlite.gz` (1.25 GB) from the
[`data-2026.12.08`](https://github.com/Dienvu1008/Language-Knowledge-Platform/releases/tag/data-2026.12.08)
release and writes `example/data/knowledge_2026.12.08.sqlite` (3.7 GB),
checking it against the checksum in `release_manifest.json`. Options:
`--out <dir>` (another directory), `--tag <tag>` (another release),
`--force` (download again).

Put the file on an SSD. On a spinning disk the first queries after opening
it take seconds.

If you already have the file elsewhere, skip the download and pass
`--db <path>` to the examples, or set `LKP_KNOWLEDGE_DB`.

Newer data, English, Vietnamese, German and Chinese (`docs/releases/2026.12.18.md`):

```
# Packs, plain SQLite; open them with LexiconSdkBuilder.openPacks.
dart run example/download_release.dart --tag data-2026.12.18 --languages en,vi
dart run example/download_release.dart --tag data-2026.12.18 --packs de-core
# The full release (5.5 GB in 3 parts, 11.4 GB on disk); then pass --db.
dart run example/download_release.dart --tag data-2026.12.18-full
```

For packs, `--languages` takes every pack of a language (core, ext, audio,
media), `--packs` single packs; dependencies are added (`en-ext` needs
`en-core`) and each file is checked against `catalog.json`. Without either
option all 16 packs are downloaded (2.94 GB). The parts of the full release
are checked against `SHA256SUMS.txt` and the database against
`release_manifest.json`. Every download resumes when run again.

## 2. Run the basic example

```
dart run example/lexicon_sdk_example.dart
```

It searches `house`, `nguoi` (no diacritics, finds `người`) and
`dictonary` (a typo), autocompletes `xe`, prints the full entry for
`house` (English and Vietnamese glosses merged into one entry), looks up
`bank` in "She ran to the bank of the river." and saves a sense to a
temporary User_Database.

## 3. Try the dictionary

```
dart run example/dictionary_cli.dart
```

Type a word or phrase in English or Vietnamese, with or without
diacritics. Each search prints the search time and the time to load the
entries. Commands:

| Command | Effect |
|---|---|
| `<word or phrase>` | Search, then show the best entries |
| `/ac <prefix>` | Autocomplete |
| `/lookup [en\|vi] <text>` | Tokenize a sentence and look up every word in context |
| `/lang en\|vi\|any` | Restrict searches to English or Vietnamese headwords |
| `/entries <n>` | Entries shown per search (default 3) |
| `/full` | Show every sense instead of 5 per gloss language |
| `/bench` | Time a fixed set of searches, autocompletes and lookups (3 passes) |
| `/quit` | Exit |

### Vietnamese in the Windows console

Use Windows Terminal, and switch the console to UTF-8 before running:

```
chcp 65001
```

The classic console window may not show or accept Vietnamese characters.

## Using the SDK in your own code

```dart
import 'dart:io';
import 'package:lexicon_sdk/lexicon_sdk.dart';

Future<void> main() async {
  final opened = await LexiconSdkBuilder().openFiles(
    knowledgeDatabase: File('knowledge_2026.12.08.sqlite'),
    userDatabase: File('user.sqlite'), // saved words, history; optional
  );
  final sdk = switch (opened) {
    Success(:final value) => value,
    Failure(:final error) => throw StateError(error.message),
  };

  final hits = await sdk.search('xe đạp', limit: 5);
  for (final h in hits.valueOrNull ?? const <SearchResult>[]) {
    print('${h.headword} [${h.languageCode.tag}] ${h.gloss}');
  }
  await sdk.close();
}
```

Every SDK call returns a `Result` (`Success` or `Failure`); expected
problems such as a missing file never throw.

## License of the data

The dictionary data is CC BY-SA 4.0: "Wiktionary contributors, via
Kaikki.org (Wiktextract by Tatu Ylonen)". Apps that show it must display
this attribution; `sdk.attributionForLexeme` and `sdk.attributionForSense`
return it per record. See `LICENSE-DATA.txt` next to the downloaded file.