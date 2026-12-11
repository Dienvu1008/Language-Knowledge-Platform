@Timeout(Duration(minutes: 15))
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:glados/glados.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:lexicon_search/lexicon_search.dart';

const _headwordKinds = {
  MatchKind.exact,
  MatchKind.exactFolded,
  MatchKind.prefix,
  MatchKind.prefixFolded,
};

String _key(SearchResult r) =>
    '${r.matchKind.name} ${r.stableId.value} ${r.headword}';

List<String> _headwordMatches(List<SearchResult> rs) => [
      for (final r in rs)
        if (r.matchedField == MatchedField.headword &&
            _headwordKinds.contains(r.matchKind))
          _key(r),
    ];

String _full(SearchResult r) => '${r.matchKind.name} ${r.matchedField.name} '
    '${r.stableId.value} ${r.headword} ${r.gloss} ${r.score}';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Feature: vocabulary-selection, Property VS5: Skipping packs of other languages
  // **Validates: Requirements 6.1**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'with a source language, skipping the packs of other languages gives '
      'the same results', (seed) async {
    final dir = Directory.systemTemp.createTempSync('vs5_');
    KnowledgePackSet? set;
    try {
      final release =
          await writeRandomRelease(File('${dir.path}/full.sqlite'), seed);
      final split = await splitRelease(SplitConfig(
        release: release.file,
        outputDirectory: Directory('${dir.path}/packs'),
        version: 'p1',
        tierAssignment: release.tierAssignment,
      ));
      set = (await KnowledgePackSet.open([for (final p in split.packs) p.file]))
          .valueOrNull!;
      final engines = [
        for (final r in set.packRepositories) KnowledgeSearchEngine(r.database),
      ];
      final all = MultiPackSearchEngine(engines);
      final skipping = MultiPackSearchEngine(engines,
          languages: [for (final p in set.packs) p.languages]);
      for (final lang in set.languages) {
        for (final q in release.lemmas) {
          expect(
              (await skipping.search(q, sourceLanguage: lang, limit: 50))
                  .map(_full),
              (await all.search(q, sourceLanguage: lang, limit: 50)).map(_full),
              reason: '$q ${lang.tag}');
          expect(await skipping.autocomplete(q, sourceLanguage: lang),
              await all.autocomplete(q, sourceLanguage: lang),
              reason: '$q ${lang.tag}');
        }
      }
    } finally {
      await set?.close();
      dir.deleteSync(recursive: true);
    }
  });

  // Feature: language-packs, Property LP6: Search over a Pack_Set
  // **Validates: Requirements 4.3**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'exact and prefix matches over the packs equal those of the release, '
      'and exact matches come first', (seed) async {
    final dir = Directory.systemTemp.createTempSync('lp6_');
    final closers = <Future<void> Function()>[];
    try {
      final release =
          await writeRandomRelease(File('${dir.path}/full.sqlite'), seed);
      final split = await splitRelease(SplitConfig(
        release: release.file,
        outputDirectory: Directory('${dir.path}/packs'),
        version: 'p1',
        tierAssignment: release.tierAssignment,
      ));
      final single = KnowledgeDatabase.openReadOnly(release.file);
      closers.add(single.close);
      final set = (await KnowledgePackSet.open(
              [for (final p in split.packs) p.file]))
          .valueOrNull!;
      closers.add(set.close);
      final one = KnowledgeSearchEngine(single);
      final multi = MultiPackSearchEngine([
        for (final r in set.packRepositories) KnowledgeSearchEngine(r.database),
      ]);

      final queries = {
        for (final l in release.lemmas) ...[
          l,
          l.toUpperCase(),
          if (l.length > 1) l.substring(0, l.length - 1),
          l.substring(0, 1),
        ],
      }.toList()
        ..sort();
      for (final q in queries) {
        final want = await one.search(q, limit: 1000);
        final got = await multi.search(q, limit: 1000);
        expect(_headwordMatches(got), _headwordMatches(want), reason: q);
        // Exact headword matches precede every other result.
        final firstOther = got.indexWhere((r) =>
            r.matchKind != MatchKind.exact &&
            r.matchKind != MatchKind.exactFolded);
        if (firstOther >= 0) {
          expect(
              got.skip(firstOther).where((r) =>
                  r.matchKind == MatchKind.exact ||
                  r.matchKind == MatchKind.exactFolded),
              isEmpty,
              reason: q);
        }
        // Fuzzy suggestions only when no pack has an exact headword.
        final exact = want.any((r) =>
            r.matchedField == MatchedField.headword &&
            (r.matchKind == MatchKind.exact ||
                r.matchKind == MatchKind.exactFolded));
        if (exact) {
          expect(got.where((r) => r.matchKind == MatchKind.fuzzy), isEmpty,
              reason: q);
        }
        expect(await multi.autocomplete(q, limit: 1000),
            await one.autocomplete(q, limit: 1000),
            reason: q);
      }
    } finally {
      for (final c in closers) {
        await c();
      }
      dir.deleteSync(recursive: true);
    }
  });
}
