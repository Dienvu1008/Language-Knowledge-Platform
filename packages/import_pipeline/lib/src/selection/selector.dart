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
    List<List<String>> senseTags = const [],
  })  : lexemeIds = List.unmodifiable(lexemeIds),
        senseTags = List.unmodifiable(senseTags);

  final String word;
  final List<String> lexemeIds;

  /// Every lexeme of the Word is a form-of entry (never selected).
  final bool formOfOnly;

  /// Every lexeme of the Word is a proper noun.
  final bool properNoun;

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
  });

  final int coreSize;
  final int maxWords;
  final Set<String> demoteTags;
  final double demoteBy;
  final double properNounPenalty;
  final double capitalizedPenalty;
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

/// Places Words in tiers (Requirement 2.2, 2.3, 2.4): Curated_List Words
/// first in core (in list order), then the others by Score (higher first,
/// unscored last, ties by code point) into core up to `coreSize`, then ext
/// up to `maxWords`. Form-of-only Words are `none`. Throws [ArgumentError]
/// when the Curated_List Words do not fit into core.
Map<String, Tier> assignTiers(Map<String, WordInfo> words,
    Map<String, Scored> scores, List<String> curated, SelectionRules rules) {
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
      return compareCodePoints(a, b);
    });
  final ranked = [...core, ...rest];
  for (final (i, word) in ranked.indexed) {
    out[word] = i < math.max(rules.coreSize, core.length)
        ? Tier.core
        : i < rules.maxWords
            ? Tier.ext
            : Tier.none;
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
  });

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
    );
  }
}

// ---------------------------------------------------------------------------
// Selection over a release (Requirement 2, 7.1)
// ---------------------------------------------------------------------------

/// Result for one language.
final class LanguageSelection {
  LanguageSelection(this.language, this.words, this.tiers, this.scores,
      this.report);

  final String language;
  final Map<String, WordInfo> words;
  final Map<String, Tier> tiers;
  final Map<String, Scored> scores;
  final Map<String, Object?> report;
}

/// Reads Curated_List words: one word per line, or column [column] of a
/// comma or tab separated file. Lines starting with `#` and a header row
/// whose first cell is not a word are skipped.
List<String> readCuratedList(SelectionSource s) {
  final column = s.options['column'] as int? ?? 0;
  final out = <String>[];
  for (final path in s.files) {
    for (final line in File(path).readAsLinesSync()) {
      final t = line.trim();
      if (t.isEmpty || t.startsWith('#')) continue;
      final cells = t.contains('\t') ? t.split('\t') : t.split(',');
      if (column >= cells.length) continue;
      final w = cells[column].trim().replaceAll('"', '');
      if (w.isEmpty) continue;
      out.add(w);
    }
  }
  return out;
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
      {Set<String> formOfOnly = const {}}) {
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
  static const _tokenizer = DefaultUnicodeStrategy();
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
  for (final r in db.select('SELECT stable_id, lemma FROM main.lexeme '
      'WHERE language_code = ? ORDER BY stable_id', [lang])) {
    byWord.putIfAbsent(r.columnAt(1) as String, () => []).add(r.columnAt(0) as String);
  }
  final words = <String, WordInfo>{};
  for (final e in byWord.entries) {
    final metas = [for (final id in e.value) metaByLexeme[id]];
    words[e.key] = WordInfo(
      word: e.key,
      lexemeIds: e.value,
      formOfOnly: metas.every((m) => m != null && m.$1),
      properNoun: metas.every((m) => m != null && m.$2),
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
  for (final f in config.frequency) {
    final table = <String, double>{};
    for (final path in f.files) {
      table.addAll(readCbpack(File(path)));
    }
    final perSyllable =
        (f.options['perSyllablePenalty'] as num?)?.toDouble() ?? 0.5;
    for (final w in words.keys) {
      final parts = w.toLowerCase().split(' ');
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
  final matcher = WordMatcher(words.keys, forms, formOfOnly: {
    for (final w in words.values)
      if (w.formOfOnly) w.word,
  });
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
    // few occurrences.
    final minCount = corpusSource.options['minCount'] as int? ?? 3;
    if (total > 0) {
      for (final e in counts.entries) {
        if (e.value < minCount) continue;
        final z = _zipf(e.value, total);
        final bound = signals[e.key]!['wordfreq'];
        // D5: a phrase takes the lower of its corpus value and its
        // component bound.
        signals[e.key]!['corpus'] =
            e.key.contains(' ') && bound != null ? math.min(z, bound) : z;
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
  final tiers = assignTiers(words, scores, curated, rules);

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
    final curatedSet = curated.toSet();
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
    };
  }

  final report = <String, Object?>{
    'language': lang,
    'coreSize': rules.coreSize,
    'maxWords': rules.maxWords,
    'words': words.length,
    'formOfOnlyWords': words.values.where((w) => w.formOfOnly).length,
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
  return LanguageSelection(lang, words, tiers, scores, report);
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
