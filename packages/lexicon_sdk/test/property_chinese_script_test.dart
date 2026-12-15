@Timeout(Duration(minutes: 10))
library;

import 'dart:io';

import 'package:glados/glados.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';

void main() {
  final zh = LanguageCode('zh');

  // Feature: chinese-language, Property ZH4: Script
  // **Validates: Requirements 3.3, 4.1, 4.2**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'lookup and search by the Traditional spelling return the Lexemes of '
      'the Simplified one', (seed) async {
    final dir = Directory.systemTemp.createTempSync('zh4_');
    final file = File('${dir.path}/zh.db');
    final words = await writeRandomChineseRelease(file, seed);
    final sdk = (await LexiconSdkBuilder().openFiles(knowledgeDatabase: file))
        .valueOrNull!;
    try {
      Future<List<List<String>>> lookAll(String text) async {
        final out = <List<String>>[];
        for (final t in (await sdk.tokenize(text, zh)).valueOrNull!) {
          final r = (await sdk.lookupToken(
                  t,
                  text,
                  zh,
                  LookupContext(
                      token: t,
                      surroundingText: text,
                      sourceLanguage: zh,
                      kind: LookupContextKind.example)))
              .valueOrNull!;
          out.add([for (final c in r.candidates) c.lexeme.id.value]);
        }
        return out;
      }

      Future<Set<String>> exact(String q) async => {
            for (final r in (await sdk.search(q, limit: 50)).valueOrNull!)
              if (r.matchKind == MatchKind.exact) r.lexemeId.value,
          };

      for (final w in words) {
        // The texts segment alike (the Words and Zipf values correspond),
        // so token i of one is token i of the other.
        final s = await lookAll(w.simplified);
        expect(s.expand((ids) => ids), containsAll(w.lexemeIds),
            reason: w.simplified);
        expect(await lookAll(w.traditional), s, reason: w.traditional);
        final bySimplified = await exact(w.simplified);
        expect(bySimplified, w.lexemeIds.toSet(), reason: w.simplified);
        expect(await exact(w.traditional), bySimplified,
            reason: w.traditional);
      }
    } finally {
      await sdk.close();
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });
}
