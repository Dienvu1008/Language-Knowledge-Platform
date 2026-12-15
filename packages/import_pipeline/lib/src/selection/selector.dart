import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../example_linker.dart' show longestMatches;
import 'cbpack.dart';

// ---------------------------------------------------------------------------
// Pure core: scoring and tier placement (vocabulary-selection Requirement 2)
// ---------------------------------------------------------------------------

/// One Word (a distinct lemma of a language) with what the selector knows
/// about its lexemes.
final class WordInfo {
  WordInfo({
    required this.word,
    required List<String> lexemeIds,
    this.formOfOnly = false,
    this.properNoun = false,
    bool? hasProperNoun,
    Set<String> partsOfSpeech = const {},
    List<List<String>> senseTags = const [],
  })  : lexemeIds = List.unmodifiable(lexemeIds),
        hasProperNoun = hasProperNoun ?? properNoun,
        partsOfSpeech = Set.unmodifiable(partsOfSpeech),
        senseTags = List.unmodifiable(senseTags);

  final String word;
  final List<String> lexemeIds;

  /// Every lexeme of the Word is a form-of entry (never selected).
  final bool formOfOnly;

  /// Every lexeme of the Word is a proper noun.
  final bool properNoun;

  /// At least one lexeme of the Word is a proper noun ("Brunswick" has a
  /// name lexeme and a noun lexeme).
  final bool hasProperNoun;

  /// Parts of speech of the Word's lexemes.
  final Set<String> partsOfSpeech;

  /// Tags of every sense of every lexeme.
  final List<List<String>> senseTags;
}

/// Tier of a Word.
enum Tier { core, ext, none }

/// Scoring rules of one language.
final class SelectionRules {
  const SelectionRules({
    this.coreSize = 20000,
    this.maxWords = 100000,
    this.demoteTags = const {
      'obsolete',
      'archaic',
      'rare',
      'dated',
      'misspelling'
    },
    this.demoteBy = 1.5,
    this.properNounPenalty = 1.0,
    this.capitalizedPenalty = 1.0,
    this.demotePartsOfSpeech = const {},
    this.partOfSpeechPenalty = 1.0,
    this.properNounCoreMinScore,
  });

  final int coreSize;
  final int maxWords;
  final Set<String> demoteTags;
  final double demoteBy;
  final double properNounPenalty;
  final double capitalizedPenalty;

  /// A Word whose every lexeme has one of these parts of speech (phrasebook
  /// entries such as "what is her name") loses [partOfSpeechPenalty].
  final Set<String> demotePartsOfSpeech;
  final double partOfSpeechPenalty;

  /// When set, a Word with a proper-noun lexeme enters core only if it is
  /// on a Curated_List or its Score reaches this value ("London" yes,
  /// "Brunswick" no); otherwise it is placed from ext on.
  final double? properNounCoreMinScore;
}

/// A Word's Score and the signal that produced it (null when no signal
/// applied; such Words rank after every scored Word).
typedef Scored = ({double? score, String signal});

/// Signal values of one Word on the Zipf scale, by signal name.
typedef Signals = Map<String, double>;

/// Score of [w] from its [signals], [bonus] and the [rules] (D3 to D5): the
/// highest signal, plus the bonus, minus penalties. [hasLowercase] tells
/// whether the lowercase spelling of a capitalized Word is also a Word.
Scored scoreWord(WordInfo w, Signals signals, SelectionRules rules,
    {double bonus = 0, bool hasLowercase = false}) {
  String? best;
  double? value;
  for (final name in signals.keys.toList()..sort()) {
    final v = signals[name]!;
    if (value == null || v > value) {
      value = v;
      best = name;
    }
  }
  if (value == null) return (score: null, signal: 'none');
  var s = value + bonus;
  if (w.senseTags.isNotEmpty &&
      w.senseTags.every((t) => t.any(rules.demoteTags.contains))) {
    s -= rules.demoteBy;
  }
  if (w.partsOfSpeech.isNotEmpty &&
      w.partsOfSpeech.every(rules.demotePartsOfSpeech.contains)) {
    s -= rules.partOfSpeechPenalty;
  }
  if (w.properNoun) s -= rules.properNounPenalty;
  if (hasLowercase && w.word != w.word.toLowerCase()) {
    s -= rules.capitalizedPenalty;
  }
  return (score: s, signal: best!);
}

/// Code point order, the tie-break of every ranking.
int compareCodePoints(String a, String b) {
  final x = a.runes.iterator, y = b.runes.iterator;
  while (true) {
    final hx = x.moveNext(), hy = y.moveNext();
    if (!hx || !hy) return hx == hy ? 0 : (hx ? 1 : -1);
    final c = x.current.compareTo(y.current);
    if (c != 0) return c;
  }
}

/// Whether [w] may enter core without a Curated_List
/// ([SelectionRules.properNounCoreMinScore]).
bool mayEnterCore(WordInfo w, Scored? s, SelectionRules rules) {
  final min = rules.properNounCoreMinScore;
  if (min == null || !w.hasProperNoun) return true;
  final score = s?.score;
  return score != null && score >= min;
}

/// Compares tie-break keys: higher values first, element by element; a
/// missing key ranks last.
int compareTieBreak(List<double>? a, List<double>? b) {
  if (a == null || b == null) return a == b ? 0 : (a == null ? 1 : -1);
  for (var i = 0; i < math.min(a.length, b.length); i++) {
    final c = b[i].compareTo(a[i]);
    if (c != 0) return c;
  }
  return b.length.compareTo(a.length);
}

/// Places Words in tiers (Requirement 2.2, 2.3, 2.4): Curated_List Words
/// first in core (in list order), then the others by Score (higher first,
/// unscored last, equal Scores by [tieBreak], then by code point) into core
/// up to `coreSize`, then ext up to `maxWords`. Words that
/// [mayEnterCore] rejects keep their rank but skip core. Form-of-only Words
/// are `none`. Throws [ArgumentError] when the Curated_List Words do not
/// fit into core.
Map<String, Tier> assignTiers(Map<String, WordInfo> words,
    Map<String, Scored> scores, List<String> curated, SelectionRules rules,
    {Map<String, List<double>> tieBreak = const {}}) {
  final out = <String, Tier>{};
  final placed = <String>{};
  final core = <String>[];
  for (final c in curated) {
    final w = words[c];
    if (w == null || w.formOfOnly || !placed.add(c)) continue;
    core.add(c);
  }
  if (core.length > rules.coreSize) {
    throw ArgumentError.value(core.length, 'curated',
        'more Curated_List Words than coreSize (${rules.coreSize})');
  }
  final rest = [
    for (final w in words.values)
      if (!w.formOfOnly && !placed.contains(w.word)) w.word,
  ]..sort((a, b) {
      final sa = scores[a]?.score, sb = scores[b]?.score;
      if (sa != sb) {
        if (sa == null) return 1;
        if (sb == null) return -1;
        final c = sb.compareTo(sa);
        if (c != 0) return c;
      }
      final t = compareTieBreak(tieBreak[a], tieBreak[b]);
      if (t != 0) return t;
      return compareCodePoints(a, b);
    });
  // Fill core first, deferring Words that may not enter it; the deferred
  // Words keep their order and lead the rest.
  final coreCap = math.max(rules.coreSize, core.length);
  final deferred = <String>[];
  var next = 0;
  while (core.length < coreCap && next < rest.length) {
    final word = rest[next++];
    if (mayEnterCore(words[word]!, scores[word], rules)) {
      core.add(word);
    } else {
      deferred.add(word);
    }
  }
  final after = [...deferred, ...rest.sublist(next)];
  for (final word in core) {
    out[word] = Tier.core;
  }
  for (final (i, word) in after.indexed) {
    out[word] = core.length + i < rules.maxWords ? Tier.ext : Tier.none;
  }
  for (final w in words.values) {
    if (w.formOfOnly) out[w.word] = Tier.none;
  }
  return out;
}

// ---------------------------------------------------------------------------
// Configuration and licenses (Requirement 1)
// ---------------------------------------------------------------------------

/// License identifiers allowed for selection inputs (Requirement 1.1).
bool isAllowedLicense(String id) {
  final u = id.toUpperCase();
  if (u.contains('-NC') || u.contains('-ND')) return false;
  return u.startsWith('CC0') ||
      u.startsWith('CC-BY-') ||
      u == 'MIT' ||
      u == 'APACHE-2.0' ||
      u.startsWith('BSD-') ||
      u == 'ODBL-1.0';
}

/// A Frequency_Source, Curated_List or corpus with its license.
final class SelectionSource {
  SelectionSource(this.kind, this.files, this.license, this.attribution,
      [this.options = const {}]);

  final String kind;
  final List<String> files;
  final String license;
  final String attribution;
  final Map<String, Object?> options;

  Map<String, Object?> toJson() => {
        'kind': kind,
        'files': [for (final f in files) File(f).uri.pathSegments.last],
        'license': license,
        'attribution': attribution,
      };

  static SelectionSource parse(String kind, Map<String, Object?> m) {
    final files = switch (m['file'] ?? m['files']) {
      final String f => [f],
      final List<Object?> l => [for (final f in l) f! as String],
      _ => throw FormatException('$kind: "file" or "files" is required'),
    };
    final license = m['license'];
    final attribution = m['attribution'];
    if (license is! String || attribution is! String || attribution.isEmpty) {
      throw FormatException('$kind ${files.first}: "license" and '
          '"attribution" are required');
    }
    if (!isAllowedLicense(license)) {
      throw FormatException('$kind ${files.first}: license $license is not '
          'allowed for a commercial product');
    }
    return SelectionSource(kind, files, license, attribution, m);
  }
}

/// Selection_Config of one language.
final class LanguageConfig {
  LanguageConfig({
    required this.language,
    required this.rules,
    required this.frequency,
    required this.curated,
    required this.corpus,
    this.bonusFrom,
    this.bonus = 0,
    this.segmentation = false,
  });

  /// Corpus sentences are segmented into Words by [ChineseStrategy] with
  /// the first frequency table (chinese-language task 3.3); for languages
  /// written without spaces.
  final bool segmentation;

  final String language;
  final SelectionRules rules;
  final List<SelectionSource> frequency;
  final List<SelectionSource> curated;
  final SelectionSource? corpus;

  /// Language whose core Words' translations give this language a bonus.
  final String? bonusFrom;
  final double bonus;

  List<SelectionSource> get sources =>
      [...frequency, ...curated, if (corpus != null) corpus!];

  static LanguageConfig parse(String language, Map<String, Object?> m) {
    final rules = (m['rules'] as Map<String, Object?>?) ?? const {};
    double d(String k, double fallback) =>
        (rules[k] as num?)?.toDouble() ?? fallback;
    final tb = m['translationBonus'] as Map<String, Object?>?;
    return LanguageConfig(
      language: language,
      rules: SelectionRules(
        coreSize: m['coreSize'] as int? ?? 20000,
        maxWords: m['maxWords'] as int? ?? 100000,
        demoteTags: {
          for (final t in (rules['demoteTags'] as List?) ??
              const SelectionRules().demoteTags.toList())
            t as String,
        },
        demoteBy: d('demoteBy', 1.5),
        properNounPenalty: d('properNounPenalty', 1.0),
        capitalizedPenalty: d('capitalizedPenalty', 1.0),
        demotePartsOfSpeech: {
          for (final p in (rules['demotePartsOfSpeech'] as List?) ?? const [])
            p as String,
        },
        partOfSpeechPenalty: d('partOfSpeechPenalty', 1.0),
        properNounCoreMinScore:
            (rules['properNounCoreMinScore'] as num?)?.toDouble(),
      ),
      frequency: [
        for (final f in (m['frequency'] as List?) ?? const [])
          SelectionSource.parse((f as Map<String, Object?>)['type'] as String? ?? 'wordfreq', f),
      ],
      curated: [
        for (final c in (m['curated'] as List?) ?? const [])
          SelectionSource.parse('curated', c as Map<String, Object?>),
      ],
      corpus: switch (m['corpus']) {
        final Map<String, Object?> c => SelectionSource.parse('tatoeba', c),
        _ => null,
      },
      bonusFrom: tb?['from'] as String?,
      bonus: (tb?['bonus'] as num?)?.toDouble() ?? 0,
      segmentation: m['segmentation'] as bool? ?? false,
    );
  }
}

// ---------------------------------------------------------------------------
// Selection over a release (Requirement 2, 7.1)
// ---------------------------------------------------------------------------

/// Result for one language.
final class LanguageSelection {
  LanguageSelection(this.language, this.words, this.tiers, this.scores,
      this.report, {this.wordFrequencies = const {}});

  final String language;
  final Map<String, WordInfo> words;
  final Map<String, Tier> tiers;
  final Map<String, Scored> scores;
  final Map<String, Object?> report;

  /// For a segmented language, the Zipf value the segmenter used for each
  /// Word and form that has one (chinese-language D5); written to
  /// `word_frequencies.tsv` for `split_release`.
  final Map<String, double> wordFrequencies;
}

/// Reads Curated_List words: one word per line, or column [column] of a
/// comma or tab separated file. Lines starting with `#` and a header row
/// whose first cell is not a word are skipped.
///
/// Options for lists that hold several headwords per cell, such as the
/// Deutsch im Blick deck (`"der Student, die Studentin"`, `"tschüss! (inf.)"`):
/// - `listSeparator`: splits a cell into headwords (for example `", "`);
/// - `stripPrefixes`: leading words to drop (for example German articles);
/// - `cleanup: true`: drops parenthesized notes and trailing `!`, `?`, `.`
///   and `…`, and headwords that still end in an ellipsis.
List<String> readCuratedList(SelectionSource s) {
  final column = s.options['column'] as int? ?? 0;
  final separator = s.options['listSeparator'] as String?;
  final prefixes = [
    for (final p in (s.options['stripPrefixes'] as List?) ?? const [])
      '${p as String} ',
  ];
  final cleanup = s.options['cleanup'] == true;
  final out = <String>[];
  String clean(String w) {
    var v = w.trim();
    if (cleanup) {
      v = v.replaceAll(_parenthesized, '').trim();
      v = v.replaceAll(_trailingMarks, '').trim();
    }
    for (final p in prefixes) {
      if (v.startsWith(p)) {
        v = v.substring(p.length).trim();
        break;
      }
    }
    return v;
  }

  for (final path in s.files) {
    for (final line in _readLines(File(path))) {
      final t = line.trim();
      if (t.isEmpty || t.startsWith('#')) continue;
      final cells = t.contains('\t') ? t.split('\t') : t.split(',');
      if (column >= cells.length) continue;
      final cell = cells[column].trim().replaceAll('"', '');
      for (final part in separator == null ? [cell] : cell.split(separator)) {
        final w = clean(part);
        if (w.isEmpty || (cleanup && w.contains('...'))) continue;
        out.add(w);
      }
    }
  }
  return out;
}

final RegExp _parenthesized = RegExp(r'\s*\([^)]*\)');
final RegExp _trailingMarks = RegExp(r'[!?.…]+$');

/// Lines of a word list file. Lists saved from spreadsheet programs are often
/// Windows-1252 rather than UTF-8, so a file that is not valid UTF-8 is read
/// as Latin-1; a UTF-8 byte order mark is dropped.
List<String> _readLines(File file) {
  final bytes = file.readAsBytesSync();
  String text;
  try {
    text = utf8.decode(bytes);
  } on FormatException {
    text = latin1.decode(bytes);
  }
  if (text.startsWith('\uFEFF')) text = text.substring(1);
  return const LineSplitter().convert(text);
}

/// Tatoeba sentences of [s] whose language column is [tatoebaLanguage], as
/// (id, text), sorted by id.
List<(int, String)> readTatoeba(SelectionSource s) {
  final lang = s.options['tatoebaLanguage'] as String?;
  final out = <(int, String)>[];
  for (final path in s.files) {
    for (final line in File(path).readAsLinesSync()) {
      final cells = line.split('\t');
      if (cells.length < 3) continue;
      final id = int.tryParse(cells[0]);
      if (id == null || (lang != null && cells[1] != lang)) continue;
      out.add((id, cells[2]));
    }
  }
  out.sort((a, b) => a.$1.compareTo(b.$1));
  return out;
}

/// Matches tokens of sentences against Words: exact lemma, then a form,
/// then the lowercased lemma (as the example linker does).
final class WordMatcher {
  /// [formOfOnly] Words ("ran") give way to the Words they are forms of
  /// ("run"), as in the example linker.
  WordMatcher(Iterable<String> lemmas, Map<String, Set<String>> forms,
      {Set<String> formOfOnly = const {},
      LanguageStrategy tokenizer = const DefaultUnicodeStrategy()})
      : _tokenizer = tokenizer {
    for (final l in lemmas) {
      _exact.add(l);
      _lower.putIfAbsent(l.toLowerCase(), () => <String>{}).add(l);
    }
    _forms.addAll(forms);
    _formOfOnly.addAll(formOfOnly);
  }

  final _formOfOnly = <String>{};
  final _exact = <String>{};
  final _lower = <String, Set<String>>{};
  final _forms = <String, Set<String>>{};
  final LanguageStrategy _tokenizer;
  static final _letter = RegExp(r'\p{L}', unicode: true);

  /// Calls [onWords] with the Words of each match, and returns the number
  /// of word tokens (tokens with a letter) and of tokens in a match.
  (int tokens, int matched) scan(String sentence,
      void Function(Set<String> words, int length) onWords) {
    final tokens = [
      for (final t in _tokenizer.tokenize(sentence)) t.text,
    ];
    var wordTokens = 0;
    for (final t in tokens) {
      if (_letter.hasMatch(t)) wordTokens++;
    }
    var matched = 0;
    List<String> lookup(String text, {required bool exact}) {
      if (exact) {
        final isWord = _exact.contains(text);
        if (isWord && !_formOfOnly.contains(text)) return [text];
        final f = _forms[text];
        if (f != null) return f.toList()..sort(compareCodePoints);
        return isWord ? [text] : const [];
      }
      final l = _lower[text];
      return l == null ? const [] : (l.toList()..sort(compareCodePoints));
    }

    for (final m in longestMatches(tokens, lookup)) {
      matched += m.length;
      onWords(m.lexemeIds.toSet(), m.length);
    }
    return (wordTokens, math.min(matched, wordTokens));
  }
}

double _zipf(int count, int total) =>
    math.log(count / total * 1e9) / math.ln10;

/// Selects the Words of [config] from the release [db] (with
/// `release_metadata.sqlite` attached as `meta`, or not). [selected] holds
/// the tiers of languages selected before, for the translation bonus.
LanguageSelection selectLanguage(sqlite.Database db, LanguageConfig config,
    {Map<String, Map<String, Tier>> selected = const {},
    bool hasMetadata = true}) {
  final lang = config.language;
  final rules = config.rules;

  // Words and their lexemes.
  final metaByLexeme = <String, (bool, bool, List<List<String>>)>{};
  if (hasMetadata) {
    final rows = db.select('SELECT m.lexeme_id, m.form_of_only, '
        'm.proper_noun, m.tags FROM meta.lexeme_meta m JOIN main.lexeme x '
        'ON x.stable_id = m.lexeme_id WHERE x.language_code = ?', [lang]);
    for (final r in rows) {
      metaByLexeme[r.columnAt(0) as String] = (
        r.columnAt(1) == 1,
        r.columnAt(2) == 1,
        [
          for (final t in jsonDecode(r.columnAt(3) as String) as List)
            [for (final x in t as List) x as String],
        ],
      );
    }
  }
  final byWord = <String, List<String>>{};
  final posByWord = <String, Set<String>>{};
  for (final r in db.select('SELECT stable_id, lemma, part_of_speech FROM '
      'main.lexeme WHERE language_code = ? ORDER BY stable_id', [lang])) {
    final lemma = r.columnAt(1) as String;
    byWord.putIfAbsent(lemma, () => []).add(r.columnAt(0) as String);
    final pos = r.columnAt(2);
    if (pos is String) posByWord.putIfAbsent(lemma, () => {}).add(pos);
  }
  final words = <String, WordInfo>{};
  for (final e in byWord.entries) {
    final metas = [for (final id in e.value) metaByLexeme[id]];
    words[e.key] = WordInfo(
      word: e.key,
      lexemeIds: e.value,
      formOfOnly: metas.every((m) => m != null && m.$1),
      properNoun: metas.every((m) => m != null && m.$2),
      hasProperNoun: metas.any((m) => m != null && m.$2),
      partsOfSpeech: posByWord[e.key] ?? const {},
      senseTags: [
        for (final m in metas)
          if (m != null) ...m.$3,
      ],
    );
  }
  final forms = <String, Set<String>>{};
  for (final r in db.select('SELECT f.form_text, x.lemma FROM '
      'main.lexeme_form f JOIN main.lexeme x ON x.stable_id = f.lexeme_id '
      'WHERE x.language_code = ?', [lang])) {
    forms.putIfAbsent(r.columnAt(0) as String, () => <String>{})
        .add(r.columnAt(1) as String);
  }

  // Signals.
  final signals = <String, Signals>{for (final w in words.keys) w: {}};
  final signalCounts = <String, int>{};
  // Tie-break keys (equal Scores are common: wordfreq rounds to 0.01 and
  // many Vietnamese compounds share their rarest syllable): corpus Zipf of
  // every occurrence, then fewer parts first (a phrase of common words
  // would otherwise beat single words by its mean), then the mean Zipf of
  // the parts.
  final corpusTie = <String, double>{};
  final meanTie = <String, double>{};
  for (final f in config.frequency) {
    final table = <String, double>{};
    for (final path in f.files) {
      table.addAll(readCbpack(File(path)));
    }
    final perSyllable =
        (f.options['perSyllablePenalty'] as num?)?.toDouble() ?? 0.5;
    for (final w in words.keys) {
      final parts = w.toLowerCase().split(' ');
      final known = [
        for (final p in parts)
          if (table[p] case final z?) z,
      ];
      if (known.isNotEmpty) {
        final mean = known.reduce((a, b) => a + b) / parts.length;
        meanTie[w] = math.max(meanTie[w] ?? mean, mean);
      }
      double? v;
      if (f.kind == 'wordfreq-syllables' || parts.length > 1) {
        final zs = [for (final p in parts) table[p]];
        if (zs.every((z) => z != null)) {
          final low = zs.cast<double>().reduce(math.min);
          v = f.kind == 'wordfreq-syllables'
              ? low - perSyllable * (parts.length - 1)
              : low - 1; // D5 component bound
        }
      } else {
        v = table[parts.single];
      }
      if (v != null) signals[w]![f.kind] = v;
    }
  }
  LanguageStrategy tokenizer = const DefaultUnicodeStrategy();
  final wordFrequencies = <String, double>{};
  if (config.segmentation && config.frequency.isNotEmpty) {
    // Chinese: segment with the Words and their forms (Traditional
    // spellings), weighted by the first frequency table; a form takes its
    // Word's value.
    final table = <String, double>{};
    for (final path in config.frequency.first.files) {
      table.addAll(readCbpack(File(path)));
    }
    final known = {...words.keys, ...forms.keys};
    double? zipf(String w) {
      final z = table[w];
      if (z != null) return z;
      final ls = forms[w];
      if (ls == null) return null;
      double? best;
      for (final l in ls) {
        final v = table[l];
        if (v != null && (best == null || v > best)) best = v;
      }
      return best;
    }

    tokenizer =
        ChineseStrategy(ChineseSegmenter(isWord: known.contains, zipf: zipf));
    for (final w in known) {
      if (zipf(w) case final z?) wordFrequencies[w] = z;
    }
  }
  final matcher = WordMatcher(words.keys, forms,
      formOfOnly: {
        for (final w in words.values)
          if (w.formOfOnly) w.word,
      },
      tokenizer: tokenizer);
  var coverage = <String, Object?>{};
  final corpusSource = config.corpus;
  List<(int, String)> corpus = const [];
  if (corpusSource != null) {
    corpus = readTatoeba(corpusSource);
    final counts = <String, int>{};
    var total = 0;
    for (final (id, text) in corpus) {
      if (id.isOdd) continue; // D8: even ids count
      final (tokens, _) = matcher.scan(text, (ws, _) {
        for (final w in ws) {
          counts[w] = (counts[w] ?? 0) + 1;
        }
      });
      total += tokens;
    }
    // A Word seen once in a small corpus would get a high value; require a
    // few occurrences, and more for a phrase, whose matches in example
    // sentences are less telling than a single word's.
    final minCount = corpusSource.options['minCount'] as int? ?? 3;
    final phraseMinCount =
        corpusSource.options['phraseMinCount'] as int? ?? minCount;
    if (total > 0) {
      for (final e in counts.entries) {
        corpusTie[e.key] = _zipf(e.value, total);
        final phrase = e.key.contains(' ');
        if (e.value < (phrase ? phraseMinCount : minCount)) continue;
        final z = _zipf(e.value, total);
        final s = signals[e.key]!;
        final bound = s['wordfreq'];
        if (phrase && bound != null) {
          // D5: a phrase takes the lower of its corpus value and its
          // component bound; the bound alone no longer counts as a
          // signal, or it would always win.
          s.remove('wordfreq');
          s['corpus'] = math.min(z, bound);
        } else {
          s['corpus'] = z;
        }
      }
    }
  }
  // D5: a phrase without corpus evidence is placed below its bound.
  for (final e in signals.entries) {
    if (e.key.contains(' ') &&
        !e.value.containsKey('corpus') &&
        e.value.containsKey('wordfreq')) {
      e.value['wordfreq'] = e.value['wordfreq']! - 1;
    }
  }

  // Translation bonus (D4).
  final bonusWords = <String>{};
  final from = config.bonusFrom;
  final fromTiers = from == null ? null : selected[from];
  if (from != null && fromTiers != null && config.bonus != 0) {
    final coreWords = {
      for (final e in fromTiers.entries)
        if (e.value == Tier.core) e.key,
    };
    final lowerWords = <String, Set<String>>{};
    for (final w in words.keys) {
      lowerWords.putIfAbsent(w.toLowerCase(), () => <String>{}).add(w);
    }
    final rows = db.select(
        'SELECT x.lemma, t.target_text FROM main.translation t '
        'LEFT JOIN main.word_sense s ON s.stable_id = t.word_sense_id '
        'JOIN main.lexeme x ON x.stable_id = coalesce(s.lexeme_id, '
        't.lexeme_id) WHERE x.language_code = ? AND '
        't.target_language_code = ?',
        [from, lang]);
    for (final r in rows) {
      if (!coreWords.contains(r.columnAt(0))) continue;
      final target = r.columnAt(1) as String;
      bonusWords.addAll(lowerWords[target.toLowerCase()] ?? const {});
    }
  }

  final scores = <String, Scored>{
    for (final w in words.values)
      w.word: scoreWord(w, signals[w.word]!, rules,
          bonus: bonusWords.contains(w.word) ? config.bonus : 0,
          hasLowercase: words.containsKey(w.word.toLowerCase())),
  };
  for (final s in scores.values) {
    signalCounts[s.signal] = (signalCounts[s.signal] ?? 0) + 1;
  }
  signalCounts['translationBonus'] =
      bonusWords.where((w) => !words[w]!.formOfOnly).length;

  final curated = [
    for (final c in config.curated) ...readCuratedList(c),
  ];
  final curatedSet = curated.toSet();
  final tieBreak = <String, List<double>>{
    for (final w in words.keys)
      w: [
        corpusTie[w] ?? 0,
        -' '.allMatches(w).length.toDouble(),
        meanTie[w] ?? 0,
      ],
  };
  final tiers =
      assignTiers(words, scores, curated, rules, tieBreak: tieBreak);

  // Coverage on odd-id sentences (D8).
  if (corpus.isNotEmpty) {
    var tokens = 0, core = 0, all = 0;
    for (final (id, text) in corpus) {
      if (id.isEven) continue;
      final (t, _) = matcher.scan(text, (ws, len) {
        final best = ws.map((w) => tiers[w] ?? Tier.none).reduce(
            (a, b) => a.index <= b.index ? a : b);
        if (best == Tier.core) core += len;
        if (best != Tier.none) all += len;
      });
      tokens += t;
    }
    String pct(int n) =>
        tokens == 0 ? '0' : (100 * n / tokens).toStringAsFixed(2);
    coverage = {
      'sentences': corpus.where((s) => s.$1.isOdd).length,
      'tokens': tokens,
      'corePercent': pct(math.min(core, tokens)),
      'coreAndExtPercent': pct(math.min(all, tokens)),
    };
  }

  List<String> tierWords(Tier t) {
    final ws = [
      for (final e in tiers.entries)
        if (e.value == t) e.key,
    ];
    ws.sort((a, b) {
      final ca = curatedSet.contains(a), cb = curatedSet.contains(b);
      if (ca != cb) return ca ? -1 : 1;
      final sa = scores[a]?.score, sb = scores[b]?.score;
      if (sa != sb) {
        if (sa == null) return 1;
        if (sb == null) return -1;
        final c = sb.compareTo(sa);
        if (c != 0) return c;
      }
      final t = compareTieBreak(tieBreak[a], tieBreak[b]);
      if (t != 0) return t;
      return compareCodePoints(a, b);
    });
    return ws;
  }

  Map<String, Object?> tierReport(Tier t) {
    final ws = tierWords(t);
    final lexemes = ws.fold<int>(0, (n, w) => n + words[w]!.lexemeIds.length);
    return {
      'words': ws.length,
      'lexemes': lexemes,
      'first': ws.take(50).toList(),
      'last': ws.length <= 50 ? ws : ws.sublist(ws.length - 50),
      // Score and signal of the last Words, to tune the rules.
      'lastScores': [
        for (final w in ws.length <= 50 ? ws : ws.sublist(ws.length - 50))
          '${scores[w]?.score?.toStringAsFixed(2) ?? '-'} '
              '${scores[w]?.signal ?? 'none'}',
      ],
    };
  }

  final report = <String, Object?>{
    'language': lang,
    'coreSize': rules.coreSize,
    'maxWords': rules.maxWords,
    'words': words.length,
    'formOfOnlyWords': words.values.where((w) => w.formOfOnly).length,
    'keptOutOfCore': [
      for (final w in words.values)
        if (!curatedSet.contains(w.word) &&
            !w.formOfOnly &&
            !mayEnterCore(w, scores[w.word], rules))
          w.word,
    ].length,
    'curatedListWords': curated.toSet().length,
    'curatedWordsInRelease':
        curated.toSet().where((c) => words.containsKey(c)).length,
    'signals': {
      for (final k in signalCounts.keys.toList()..sort()) k: signalCounts[k],
    },
    'tiers': {
      for (final t in Tier.values)
        if (t != Tier.none) t.name: tierReport(t),
      'none': {
        'words': tiers.values.where((t) => t == Tier.none).length,
      },
    },
    'coverage': coverage,
    'sources': [for (final s in config.sources) s.toJson()],
  };
  return LanguageSelection(lang, words, tiers, scores, report,
      wordFrequencies: wordFrequencies);
}

/// Runs the selection of every language in [configPath] over [release]
/// (with [metadata] when given) and writes `tiers.tsv`,
/// `selection_<lang>.json`, `selection_sources.json` and
/// `selection_report.md` into [out]. Languages are processed in config
/// order, so a translation bonus may use any earlier language.
Map<String, LanguageSelection> runSelection({
  required File release,
  required File? metadata,
  required File configPath,
  required Directory out,
  void Function(String)? log,
}) {
  final config = jsonDecode(configPath.readAsStringSync());
  if (config is! Map<String, Object?> || config['languages'] is! Map) {
    throw const FormatException('config: "languages" object is required');
  }
  final languages = config['languages'] as Map<String, Object?>;
  final parsed = [
    for (final e in languages.entries)
      LanguageConfig.parse(e.key, e.value as Map<String, Object?>),
  ];
  out.createSync(recursive: true);
  final db = sqlite.sqlite3.open(release.path, mode: sqlite.OpenMode.readOnly);
  final results = <String, LanguageSelection>{};
  try {
    final hasMetadata = metadata != null && metadata.existsSync();
    if (hasMetadata) {
      // The connection is read-only, and so is everything attached to it.
      db.execute('ATTACH DATABASE ? AS meta', [metadata.path]);
    }
    for (final lc in parsed) {
      final sw = Stopwatch()..start();
      final r = selectLanguage(db, lc,
          selected: {for (final e in results.entries) e.key: e.value.tiers},
          hasMetadata: hasMetadata);
      results[lc.language] = r;
      log?.call('${lc.language}: ${r.words.length} words, '
          '${(r.report['tiers'] as Map)['core']} (${sw.elapsed.inSeconds} s)');
    }
  } finally {
    db.dispose();
  }

  const json = JsonEncoder.withIndent('  ');
  final sep = Platform.pathSeparator;
  final lines = <String>[];
  for (final r in results.values) {
    for (final w in r.words.values) {
      final t = r.tiers[w.word]!;
      if (t == Tier.none) continue;
      for (final id in w.lexemeIds) {
        lines.add('$id\t${t.name}');
      }
    }
    File('${out.path}${sep}selection_${r.language}.json')
        .writeAsStringSync('${json.convert(r.report)}\n');
  }
  lines.sort(compareCodePoints);
  File('${out.path}${sep}tiers.tsv').writeAsStringSync(
      lines.isEmpty ? '' : '${lines.join('\n')}\n');
  // Zipf values of segmented languages for split_release (D5).
  final frequencyLines = <String>[
    for (final r in results.values)
      for (final e in r.wordFrequencies.entries)
        '${r.language}\t${e.key}\t${e.value.toStringAsFixed(2)}',
  ]..sort(compareCodePoints);
  final frequencyFile = File('${out.path}${sep}word_frequencies.tsv');
  if (frequencyLines.isNotEmpty) {
    frequencyFile.writeAsStringSync('${frequencyLines.join('\n')}\n');
  } else if (frequencyFile.existsSync()) {
    frequencyFile.deleteSync();
  }
  File('${out.path}${sep}selection_sources.json').writeAsStringSync(
      '${json.convert({
            for (final lc in parsed)
              lc.language: [for (final s in lc.sources) s.toJson()],
          })}\n');
  final md = StringBuffer('# Vocabulary selection\n\n'
      '| Language | Words | Core words | Ext words | Core lexemes | '
      'Ext lexemes | Coverage core | Coverage core + ext |\n'
      '|---|---|---|---|---|---|---|---|\n');
  for (final r in results.values) {
    final t = r.report['tiers'] as Map;
    final c = r.report['coverage'] as Map;
    md.writeln('| ${r.language} | ${r.words.length} | '
        '${(t['core'] as Map)['words']} | ${(t['ext'] as Map)['words']} | '
        '${(t['core'] as Map)['lexemes']} | ${(t['ext'] as Map)['lexemes']} | '
        '${c['corePercent'] ?? '-'}% | ${c['coreAndExtPercent'] ?? '-'}% |');
  }
  File('${out.path}${sep}selection_report.md').writeAsStringSync(md.toString());
  return results;
}
