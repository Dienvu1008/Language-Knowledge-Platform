import 'package:lexicon_core/lexicon_core.dart';

import 'language_strategies.dart';

/// German text handling (german-language Requirement 3, D4 to D6).

/// A split of a German compound: its parts as they are looked up (a noun
/// part after the first is capitalized, "Tür" in "Haustür") and the linking
/// element after each part but the last ("s" in "Arbeitszimmer", "" when
/// none).
final class CompoundSplit {
  CompoundSplit(List<String> parts, List<String> links)
      : parts = List.unmodifiable(parts),
        links = List.unmodifiable(links) {
    if (parts.length < 2 || links.length != parts.length - 1) {
      throw ArgumentError('a split has at least 2 parts and one link fewer');
    }
  }

  final List<String> parts;
  final List<String> links;

  @override
  bool operator ==(Object other) =>
      other is CompoundSplit &&
      _listEq(other.parts, parts) &&
      _listEq(other.links, links);

  @override
  int get hashCode => Object.hash(Object.hashAll(parts), Object.hashAll(links));

  @override
  String toString() => 'CompoundSplit($parts, $links)';
}

bool _listEq(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Splits German compounds into known Words (D4).
///
/// [isWord] answers for an exact spelling. A part is tried as written in the
/// word and, after the first part, capitalized ("tür" → "Tür"). Between parts
/// one of [linkingElements] may stand. Parts have at least [minPart]
/// letters. Among all splits the one with the fewest parts wins, then the
/// longest last part (the head), then the highest [frequency] sum, then the
/// first in code point order of its parts. A word that [isWord] knows is
/// never split.
final class CompoundSplitter {
  CompoundSplitter({
    required this.isWord,
    this.frequency,
    this.minPart = 3,
    this.maxParts = 4,
    this.linkingElements = const ['s', 'es', 'n', 'en', 'e', 'er', 'ens'],
  });

  final bool Function(String word) isWord;
  final double Function(String word)? frequency;
  final int minPart;
  final int maxParts;
  final List<String> linkingElements;

  static final RegExp _letters = RegExp(r'^[\p{L}]+$', unicode: true);

  String? _asWord(String raw, {required bool first}) {
    if (raw.length < minPart) return null;
    if (isWord(raw)) return raw;
    if (!first) {
      final cap = raw[0].toUpperCase() + raw.substring(1);
      if (cap != raw && isWord(cap)) return cap;
    }
    final lower = raw.toLowerCase();
    if (lower != raw && isWord(lower)) return lower;
    return null;
  }

  /// The best split of [word], or null.
  CompoundSplit? split(String word) {
    if (word.length < 2 * minPart || !_letters.hasMatch(word)) return null;
    if (isWord(word)) return null;
    final memo = <int, List<_Partial>>{};

    // All splits of word[from..] into Words, as (parts, links).
    List<_Partial> rest(int from, int depth) {
      final cached = memo[from * 16 + depth];
      if (cached != null) return cached;
      final out = <_Partial>[];
      if (depth > maxParts) return out;
      for (var end = from + minPart; end <= word.length; end++) {
        final part = _asWord(word.substring(from, end), first: from == 0);
        if (part == null) continue;
        if (end == word.length) {
          out.add(_Partial([part], const []));
          continue;
        }
        for (final link in ['', ...linkingElements]) {
          final next = end + link.length;
          if (link.isNotEmpty &&
              (next > word.length || !word.startsWith(link, end))) {
            continue;
          }
          if (next >= word.length) continue;
          for (final tail in rest(next, depth + 1)) {
            out.add(_Partial([part, ...tail.parts], [link, ...tail.links]));
          }
        }
      }
      memo[from * 16 + depth] = out;
      return out;
    }

    final all = [
      for (final p in rest(0, 1))
        if (p.parts.length >= 2) p,
    ];
    if (all.isEmpty) return null;
    double freq(_Partial p) => frequency == null
        ? 0
        : p.parts.fold(0.0, (s, w) => s + frequency!(w));
    all.sort((a, b) {
      var c = a.parts.length.compareTo(b.parts.length);
      if (c != 0) return c;
      c = b.parts.last.length.compareTo(a.parts.last.length);
      if (c != 0) return c;
      c = freq(b).compareTo(freq(a));
      if (c != 0) return c;
      return a.parts.join('\u0000').compareTo(b.parts.join('\u0000'));
    });
    return CompoundSplit(all.first.parts, all.first.links);
  }
}

final class _Partial {
  const _Partial(this.parts, this.links);
  final List<String> parts;
  final List<String> links;
}

/// Separable verb particles (D6).
const Set<String> germanSeparableParticles = {
  'ab', 'an', 'auf', 'aus', 'bei', 'dar', 'ein', 'empor', 'fest', 'fort',
  'her', 'herab', 'heran', 'herauf', 'heraus', 'herbei', 'herein', 'herum',
  'herunter', 'hervor', 'hin', 'hinab', 'hinauf', 'hinaus', 'hinein',
  'hinunter', 'hinzu', 'los', 'mit', 'nach', 'nieder', 'vor', 'voran',
  'voraus', 'vorbei', 'vorüber', 'weg', 'weiter', 'wieder', 'zu', 'zurück',
  'zusammen',
};

/// Conjunctions that open a clause; with punctuation they bound the clause a
/// particle belongs to. German sets subordinate clauses off with commas, so
/// words that are also articles or prepositions ("die", "seit", "während")
/// are left out: as clause openers they follow a comma anyway.
const Set<String> germanClauseOpeners = {
  'dass', 'weil', 'wenn', 'ob', 'obwohl', 'bevor', 'nachdem', 'sobald',
  'seitdem', 'falls', 'und', 'oder', 'aber', 'denn', 'sondern',
};

/// Finds the separable verb a token belongs to (D6).
///
/// [tokens] are the words of a sentence (no punctuation) with [breaks] the
/// indexes after which a clause ends (punctuation). [verbLemmas] gives the
/// verb lemmas a word form can be ("rufe" → {"rufen"}); [isWord] tells
/// whether a spelling is a Word. For the token at [index]:
/// - a particle: the verbs earlier in its clause joined with it;
/// - a verb form: the particle at the end of its clause joined with it.
/// Returns the separable verbs ("anrufen"), in clause order, or empty.
List<String> resolveSeparableVerb({
  required List<String> tokens,
  required Set<int> breaks,
  required int index,
  required Set<String> Function(String form) verbLemmas,
  required bool Function(String word) isWord,
  Set<String> particles = germanSeparableParticles,
}) {
  if (index < 0 || index >= tokens.length) return const [];
  // Clause bounds: after a break or before a clause opener.
  var start = index;
  while (start > 0 &&
      !breaks.contains(start - 1) &&
      !germanClauseOpeners.contains(tokens[start].toLowerCase())) {
    start--;
  }
  var end = index;
  while (end < tokens.length - 1 &&
      !breaks.contains(end) &&
      !germanClauseOpeners.contains(tokens[end + 1].toLowerCase())) {
    end++;
  }
  final out = <String>[];
  void join(String particle, int verbAt) {
    for (final lemma in verbLemmas(tokens[verbAt]).toList()..sort()) {
      final verb = '$particle$lemma';
      if (isWord(verb) && !out.contains(verb)) out.add(verb);
    }
  }

  final tapped = tokens[index].toLowerCase();
  if (particles.contains(tapped) && index == end) {
    for (var i = start; i < index; i++) {
      join(tapped, i);
    }
  } else {
    final last = tokens[end].toLowerCase();
    if (end != index && particles.contains(last)) join(last, index);
  }
  return out;
}

/// German: words as for English, multiword headwords, and lowercase
/// normalization for matching (German-language Requirement 3.1).
final class GermanStrategy implements LanguageStrategy {
  GermanStrategy({MultiwordLookup? lookup, this.maxWords = 5})
      : _inner = EnglishStrategy(lookup: lookup, maxWords: maxWords);

  final EnglishStrategy _inner;
  final int maxWords;

  @override
  List<TextSpanToken> tokenize(String text) => _inner.tokenize(text);

  @override
  String normalize(String text) => _inner.normalize(text);
}
