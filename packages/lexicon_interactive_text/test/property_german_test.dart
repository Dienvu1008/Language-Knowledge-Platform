import 'package:glados/glados.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';

const _links = ['s', 'es', 'n', 'en', 'e', 'er', 'ens'];

String _randomWord(Random r) {
  const letters = 'abdhkmortuz';
  final length = 3 + r.nextInt(4);
  return String.fromCharCodes([
    for (var i = 0; i < length; i++)
      letters.codeUnitAt(r.nextInt(letters.length)),
  ]);
}

void main() {
  // Feature: german-language, Property DE1: Compound split
  // **Validates: Requirements 3.2, 3.5**
  Glados(any.intInRange(0, 1 << 30), ExploreConfig(numRuns: 200)).test(
      'a split is made of Words, rebuilds the input and is deterministic',
      (seed) {
    final r = Random(seed);
    final words = {for (var i = 0; i < 4 + r.nextInt(12); i++) _randomWord(r)};
    final list = words.toList()..sort();
    final count = 2 + r.nextInt(3);
    final buffer = StringBuffer();
    for (var i = 0; i < count; i++) {
      if (i > 0 && r.nextBool()) buffer.write(_links[r.nextInt(_links.length)]);
      buffer.write(list[r.nextInt(list.length)]);
    }
    final input = buffer.toString();
    final splitter = CompoundSplitter(isWord: words.contains);

    final split = splitter.split(input);
    if (words.contains(input)) {
      expect(split, isNull);
      return;
    }
    expect(split, isNotNull, reason: input);
    expect(split!.parts.every(words.contains), isTrue);
    expect(split.parts.length, lessThanOrEqualTo(count));
    final rebuilt = StringBuffer(split.parts.first);
    for (var i = 1; i < split.parts.length; i++) {
      expect(['', ..._links], contains(split.links[i - 1]));
      rebuilt
        ..write(split.links[i - 1])
        ..write(split.parts[i]);
    }
    expect(rebuilt.toString(), input);
    expect(splitter.split(input), split);
    for (final w in words) {
      expect(splitter.split(w), isNull);
    }
  });

  // Feature: german-language, Property DE2: Separable verbs
  // **Validates: Requirements 3.3**
  const verbs = {
    'rufe': 'rufen',
    'kommt': 'kommen',
    'fängt': 'fangen',
    'steht': 'stehen',
    'macht': 'machen',
  };
  const fillers = ['dich', 'heute', 'morgen', 'sie', 'ihn', 'gern', 'früh'];
  final particles = germanSeparableParticles.toList()..sort();

  Glados(any.intInRange(0, 1 << 30), ExploreConfig(numRuns: 200)).test(
      'particle + lemma is found in the same clause and only there', (seed) {
    final r = Random(seed);
    final form = verbs.keys.elementAt(r.nextInt(verbs.length));
    final lemma = verbs[form]!;
    final particle = particles[r.nextInt(particles.length)];
    final known = r.nextInt(4) > 0;
    final words = {lemma, if (known) '$particle$lemma'};
    final fill = [
      for (var i = 0; i < r.nextInt(5); i++) fillers[r.nextInt(fillers.length)],
    ];
    final split = r.nextBool();
    final tokens = ['ich', form, ...fill];
    final breaks = <int>{};
    if (split) {
      breaks.add(tokens.length - 1);
      tokens.add(fillers[r.nextInt(fillers.length)]);
    }
    tokens.add(particle);

    List<String> resolve(int index) => resolveSeparableVerb(
          tokens: tokens,
          breaks: breaks,
          index: index,
          verbLemmas: (w) => w == form ? {lemma} : const {},
          isWord: words.contains,
        );

    final expected = known && !split ? ['$particle$lemma'] : <String>[];
    expect(resolve(1), expected);
    expect(resolve(tokens.length - 1), expected);
    expect(resolve(0), isEmpty);
  });
}
