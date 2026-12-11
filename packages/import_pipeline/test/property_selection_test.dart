import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';

typedef _Input = ({
  Map<String, WordInfo> words,
  Map<String, Scored> scores,
  List<String> curated,
  SelectionRules rules,
});

_Input _input(List<int> raw) {
  final words = <String, WordInfo>{};
  final scores = <String, Scored>{};
  final curated = <String>[];
  for (final (i, r) in raw.take(60).indexed) {
    final w = 'w${r % 40}';
    words[w] = WordInfo(
      word: w,
      lexemeIds: ['$w#1', if (r.isOdd) '$w#2'],
      formOfOnly: r % 11 == 0,
      hasProperNoun: r % 3 == 0,
    );
    scores[w] = (score: r % 7 == 0 ? null : (r % 13) / 2, signal: 'x');
    if (r % 5 == 0 && i.isEven) curated.add(w);
  }
  final coreSize = raw.isEmpty ? 1 : 1 + raw.first % 10;
  return (
    words: words,
    scores: scores,
    curated: curated,
    rules: SelectionRules(
        coreSize: coreSize + curated.length,
        maxWords: coreSize + curated.length + (raw.length % 15),
        properNounCoreMinScore: raw.length.isEven ? 3.0 : null),
  );
}

void main() {
  // Feature: vocabulary-selection, Property VS1: Tier sizes and Curated_List placement
  // **Validates: Requirements 2.2, 2.3, 2.4**
  Glados(any.list(any.intInRange(0, 1000)), ExploreConfig(numRuns: 100)).test(
      'core and ext respect their sizes, curated Words are core, form-of '
      'Words are none', (raw) {
    final i = _input(raw);
    final tiers = assignTiers(i.words, i.scores, i.curated, i.rules);
    expect(tiers.keys.toSet(), i.words.keys.toSet());
    final core = tiers.values.where((t) => t == Tier.core).length;
    final ext = tiers.values.where((t) => t == Tier.ext).length;
    expect(core, lessThanOrEqualTo(i.rules.coreSize));
    expect(core + ext, lessThanOrEqualTo(i.rules.maxWords));
    for (final c in i.curated) {
      if (!i.words[c]!.formOfOnly) expect(tiers[c], Tier.core, reason: c);
    }
    for (final w in i.words.values) {
      if (w.formOfOnly) expect(tiers[w.word], Tier.none, reason: w.word);
    }
    // A Word with a higher Score is never in a lower tier, outside the
    // curated ones; a Word kept out of core is never core, and otherwise
    // keeps its rank.
    final ranked = [
      for (final w in i.words.values)
        if (!w.formOfOnly && !i.curated.contains(w.word)) w.word,
    ];
    bool eligible(String w) =>
        mayEnterCore(i.words[w]!, i.scores[w], i.rules);
    for (final a in ranked) {
      if (!eligible(a)) expect(tiers[a], isNot(Tier.core), reason: a);
      for (final b in ranked) {
        final sa = i.scores[a]!.score, sb = i.scores[b]!.score;
        if (!eligible(a) && tiers[b] == Tier.core) continue;
        if (sa != null && (sb == null || sa > sb)) {
          expect(tiers[a]!.index, lessThanOrEqualTo(tiers[b]!.index),
              reason: '$a $sa vs $b $sb');
        }
      }
    }
  });

  // Feature: vocabulary-selection, Property VS2: Deterministic selection
  // **Validates: Requirements 2.1, 2.7**
  Glados2(any.list(any.intInRange(0, 1000)), any.int,
          ExploreConfig(numRuns: 100))
      .test('the tiers do not depend on the order of the Words', (raw, seed) {
    final i = _input(raw);
    final keys = i.words.keys.toList()..shuffle(Random(seed));
    final shuffled = {for (final k in keys) k: i.words[k]!};
    expect(assignTiers(shuffled, i.scores, i.curated, i.rules),
        assignTiers(i.words, i.scores, i.curated, i.rules));
  });
}
