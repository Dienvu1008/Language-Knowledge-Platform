/// Test fixtures for language packs: random full releases with every table
/// filled, and random Tier_Assignments. Used by the property tests of the
/// splitter (LP1-LP3), the pack set (LP4, LP5) and search (LP6). Not for
/// production use.
library;

import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'src/knowledge/knowledge_database.dart' show KnowledgeDatabase;

/// A random release written by [writeRandomRelease].
final class RandomRelease {
  RandomRelease(this.file, this.tierAssignment, this.lemmas);

  final File file;

  /// A random Tier_Assignment, or null when every language is `full`.
  final File? tierAssignment;

  /// The lemma pool, for random lookups.
  final List<String> lemmas;
}

const _lemmaPool = [
  'an', 'ana', 'bad', 'ban', 'bán', 'bàn', 'cat', 'cát', 'do', 'dó', 'đó',
  'ho chi', 'xe đạp', 'Haus', 'haus', 'look up', 'US', 'us',
];

/// Chinese lemmas (Simplified) and their Traditional spellings.
const _zhPool = ['学习', '学', '习', '中国', '研究', '研究生', '生命', '行'];
const _traditional = {'学习': '學習', '学': '學', '习': '習', '中国': '中國'};

const _fold = {
  'á': 'a', 'à': 'a', 'ạ': 'a', 'ó': 'o', 'đ': 'd',
};

String _folded(String s) => [
      for (final c in s.toLowerCase().split('')) _fold[c] ?? c,
    ].join();

/// Identifiers of the records written by [writeSampleRelease].
abstract final class Sample {
  static const lookLexeme = 'lex_en_look';
  static const lookUpLexeme = 'lex_en_lookup';
  static const houseLexeme = 'lex_en_house';
  static const nhaLexeme = 'lex_vi_nha';
  static const lookSense = 'sense_en_look_1';
  static const lookUpSense = 'sense_en_lookup_1';
  static const houseSense = 'sense_en_house_1';
  static const nhaSense = 'sense_vi_nha_1';
  static const enSentence = 'cs_en_1';
  static const viSentence = 'cs_vi_1';
}

/// Writes a small fixed release: English `look` (core), `look up` and
/// `house` (ext), Vietnamese `nhà`, one sense each with a Vietnamese or
/// English translation, the English corpus sentence "I look at the house."
/// linked to `look` and `house` and translated by "Tôi nhìn ngôi nhà.",
/// which is linked to `nhà`. Writes the Tier_Assignment
/// `<file>.tiers.tsv` (look core, the rest of English ext; Vietnamese
/// untiered) and returns it.
Future<File> writeSampleRelease(File file) async {
  for (final suffix in ['', '-journal']) {
    final f = File('${file.path}$suffix');
    if (f.existsSync()) f.deleteSync();
  }
  final kdb = KnowledgeDatabase(NativeDatabase(file,
      setup: (raw) => raw.execute('PRAGMA synchronous = OFF')));
  await kdb.customSelect('SELECT 1').get();
  await kdb.close();
  final db = sqlite.sqlite3.open(file.path);
  try {
    db.execute('BEGIN');
    db.execute("INSERT INTO language VALUES ('en','en'), ('vi','vi')");
    db.execute("INSERT INTO dataset_release VALUES ('s1', 'digest', 0)");
    void src(String id, String lang, String license) => db.execute(
        'INSERT INTO source_record VALUES (?, ?, ?, ?, ?, 0, ?, ?, ?, ?)', [
          id, license == 'CC-BY-2.0-FR' ? 'tatoeba' : 'dict', license,
          'Attribution $id', lang, 'd1', 'unverified', 'imported', '[]',
        ]);
    void lexeme(String id, String lemma, String lang, String gloss,
        String sense, String target, String targetLang) {
      src('src_$id', lang, 'CC-BY-SA-4.0');
      db.execute('INSERT INTO lexeme VALUES (?, ?, ?, ?, ?, ?)', [
        id, lemma, lemma.replaceAll('à', 'a'), lang, 'noun', 'src_$id']);
      db.execute('INSERT INTO lexeme_fts VALUES (?, ?, ?)',
          [id, lemma, lemma.replaceAll('à', 'a')]);
      db.execute('INSERT INTO lemma_trigram VALUES (?, ?)', [id, lemma]);
      src('src_$sense', lang, 'CC-BY-SA-4.0');
      db.execute('INSERT INTO word_sense VALUES (?, ?, ?, ?, 0, ?)',
          [sense, id, gloss, lang, 'src_$sense']);
      db.execute('INSERT INTO definition_fts VALUES (?, ?)', [sense, gloss]);
      src('src_tr_$sense', lang, 'CC-BY-SA-4.0');
      db.execute('INSERT INTO translation VALUES (?, ?, NULL, 0, ?, ?, ?, ?)', [
        'tr_$sense', sense, target, target.replaceAll('à', 'a'), targetLang,
        'src_tr_$sense']);
      db.execute('INSERT INTO translation_fts VALUES (?, ?, ?)',
          ['tr_$sense', target, target.replaceAll('à', 'a')]);
    }

    lexeme(Sample.lookLexeme, 'look', 'en', 'to use the eyes',
        Sample.lookSense, 'nhìn', 'vi');
    lexeme(Sample.lookUpLexeme, 'look up', 'en', 'to search for a word',
        Sample.lookUpSense, 'tra', 'vi');
    lexeme(Sample.houseLexeme, 'house', 'en', 'a building to live in',
        Sample.houseSense, 'nhà', 'vi');
    lexeme(Sample.nhaLexeme, 'nhà', 'vi', 'nơi để ở', Sample.nhaSense,
        'house', 'en');
    src('src_${Sample.enSentence}', 'en', 'CC-BY-2.0-FR');
    src('src_${Sample.viSentence}', 'vi', 'CC-BY-2.0-FR');
    db.execute('INSERT INTO example_sentence VALUES (?, NULL, NULL, ?, ?, ?)',
        [Sample.enSentence, 'I look at the house.', 'en',
          'src_${Sample.enSentence}']);
    db.execute('INSERT INTO example_sentence VALUES (?, NULL, NULL, ?, ?, ?)',
        [Sample.viSentence, 'Tôi nhìn ngôi nhà.', 'vi',
          'src_${Sample.viSentence}']);
    db.execute('INSERT INTO example_link VALUES (?, ?, 1), (?, ?, 1), '
        '(?, ?, 1)', [
      Sample.enSentence, Sample.lookLexeme,
      Sample.enSentence, Sample.houseLexeme,
      Sample.viSentence, Sample.nhaLexeme,
    ]);
    db.execute('INSERT INTO example_translation VALUES (?, ?), (?, ?)', [
      Sample.enSentence, Sample.viSentence,
      Sample.viSentence, Sample.enSentence,
    ]);
    db.execute('COMMIT');
  } finally {
    db.dispose();
  }
  return File('${file.path}.tiers.tsv')
    ..writeAsStringSync('${Sample.lookLexeme}\tcore\n');
}

/// Identifiers of the records written by [writeGermanSampleRelease].
abstract final class GermanSample {
  static const hausLexeme = 'l_haus';
  static const hausSense = 's_haus';
  static const houseSense = 's_house';

  /// house (en) → "Haus" (de), the link of the indirect translation.
  static const houseToHaus = 't2';

  /// house (en) → "nhà" (vi), the indirect translation of "Haus".
  static const houseToNha = 't3';
}

/// Writes a small German release: "Haus", "Tür", "rufen" (form "rufe") and
/// "anrufen" with one German sense each, and English "house". "Haus"
/// translates into English "house" only; "house" translates into "Haus"
/// and into Vietnamese "nhà", so "Haus" has the indirect Vietnamese
/// translation "nhà" (german-language tasks 3 and 4).
Future<void> writeGermanSampleRelease(File file) async {
  for (final suffix in ['', '-journal']) {
    final f = File('${file.path}$suffix');
    if (f.existsSync()) f.deleteSync();
  }
  final kdb = KnowledgeDatabase(NativeDatabase(file));
  await kdb.customSelect('SELECT 1').get();
  await kdb.close();
  final db = sqlite.sqlite3.open(file.path);
  try {
    for (final s in const [
      "INSERT INTO language VALUES ('de','German'),('en','English'),"
          "('vi','Vietnamese')",
      'INSERT INTO source_record (id, source_name, license_id, '
          'attribution_text, language_code, import_timestamp, '
          'dataset_version, verification_status, content_origin) VALUES '
          "('src','Wiktionary','CC-BY-SA-4.0','Wiktionary contributors','de',"
          "1,'1','unverified','imported')",
      "INSERT INTO lexeme VALUES ('l_haus','Haus','haus','de','noun','src'),"
          "('l_tuer','Tür','tur','de','noun','src'),"
          "('l_rufen','rufen','rufen','de','verb','src'),"
          "('l_anrufen','anrufen','anrufen','de','verb','src'),"
          "('l_house','house','house','en','noun','src')",
      "INSERT INTO lexeme_fts VALUES ('l_haus','Haus','haus'),"
          "('l_tuer','Tür','tur'),('l_rufen','rufen','rufen'),"
          "('l_anrufen','anrufen','anrufen'),('l_house','house','house')",
      "INSERT INTO lexeme_form VALUES ('f_rufe','l_rufen','rufe','inflection')",
      "INSERT INTO word_sense VALUES "
          "('s_haus','l_haus','Gebäude zum Wohnen','de',0,'src'),"
          "('s_tuer','l_tuer','Eingang','de',0,'src'),"
          "('s_rufen','l_rufen','laut sprechen','de',0,'src'),"
          "('s_anrufen','l_anrufen','telefonieren','de',0,'src'),"
          "('s_house','l_house','a building to live in','en',0,'src')",
      'INSERT INTO translation VALUES '
          "('t1','s_haus',NULL,0,'house','house','en','src'),"
          "('t2','s_house',NULL,0,'Haus','haus','de','src'),"
          "('t3','s_house',NULL,0,'nhà','nha','vi','src')",
      "INSERT INTO translation_fts VALUES ('t1','house','house'),"
          "('t2','Haus','haus'),('t3','nhà','nha')",
    ]) {
      db.execute(s);
    }
  } finally {
    db.dispose();
  }
}

/// Identifiers of the records written by [writeChineseSampleRelease].
abstract final class ChineseSample {
  static const xuexiLexeme = 'l_xuexi';
  static const xingLexeme = 'l_xing';
  static const hangLexeme = 'l_hang';
  static const ganLexeme = 'l_gan';
  static const qianLexeme = 'l_qian';
}

/// Writes a small Chinese release (chinese-language tasks 5): 研究, 研究生,
/// 生命, 起源, 学习 (Traditional 學習), 学 (學), 习 (習), 中国 (中國), 行
/// twice (xíng "to walk", háng "row"), 干 (Traditional 乾, "dry") and 乾
/// (qián, "heaven"), each with pinyin forms and one English sense, and the
/// pack format 5 `word_frequency` table with their Zipf values. With
/// [frequencies] false the table is left out (an older pack).
Future<void> writeChineseSampleRelease(File file,
    {bool frequencies = true}) async {
  for (final suffix in ['', '-journal']) {
    final f = File('${file.path}$suffix');
    if (f.existsSync()) f.deleteSync();
  }
  final kdb = KnowledgeDatabase(NativeDatabase(file));
  await kdb.customSelect('SELECT 1').get();
  await kdb.close();
  const words = [
    // id, lemma, Traditional, pinyin, gloss, zipf
    ('l_yanjiu', '研究', null, 'yánjiū', 'to research', 5.0),
    ('l_yanjiusheng', '研究生', null, 'yánjiūshēng', 'graduate student', 4.0),
    ('l_shengming', '生命', null, 'shēngmìng', 'life', 4.8),
    ('l_qiyuan', '起源', null, 'qǐyuán', 'origin', 4.0),
    (ChineseSample.xuexiLexeme, '学习', '學習', 'xuéxí', 'to study', 5.2),
    ('l_xue', '学', '學', 'xué', 'to learn', 5.5),
    ('l_xi', '习', '習', 'xí', 'to practice', 4.5),
    ('l_zhongguo', '中国', '中國', 'Zhōngguó', 'China', 6.0),
    (ChineseSample.xingLexeme, '行', null, 'xíng', 'to walk', 5.6),
    (ChineseSample.hangLexeme, '行', null, 'háng', 'row', 5.6),
    (ChineseSample.ganLexeme, '干', '乾', 'gān', 'dry', 5.0),
    (ChineseSample.qianLexeme, '乾', null, 'qián', 'heaven', 5.0),
  ];
  final db = sqlite.sqlite3.open(file.path);
  try {
    db.execute('BEGIN');
    db.execute("INSERT INTO language VALUES ('en','English'),('zh','Chinese')");
    db.execute('INSERT INTO source_record (id, source_name, license_id, '
        'attribution_text, language_code, import_timestamp, '
        'dataset_version, verification_status, content_origin) VALUES '
        "('src','CC-CEDICT','CC-BY-SA-4.0','CC-CEDICT contributors','zh',"
        "1,'1','unverified','imported')");
    if (frequencies) {
      db.execute('CREATE TABLE word_frequency (language_code TEXT NOT NULL, '
          'word TEXT NOT NULL, zipf REAL, PRIMARY KEY (language_code, word)) '
          'WITHOUT ROWID');
    }
    for (final (id, lemma, traditional, pinyin, gloss, zipf) in words) {
      db.execute("INSERT INTO lexeme VALUES (?, ?, ?, 'zh', ?, 'src')", [
        id, lemma, lemma, id == ChineseSample.qianLexeme ? 'noun' : 'unknown'
      ]);
      db.execute('INSERT INTO lexeme_fts VALUES (?, ?, ?)', [id, lemma, lemma]);
      db.execute('INSERT INTO lemma_trigram VALUES (?, ?)', [id, lemma]);
      if (traditional != null) {
        db.execute("INSERT INTO lexeme_form VALUES (?, ?, ?, 'traditional')",
            ['${id}_t', id, traditional]);
      }
      db.execute("INSERT INTO lexeme_form VALUES (?, ?, ?, 'romanization')",
          ['${id}_p', id, pinyin]);
      db.execute("INSERT INTO word_sense VALUES (?, ?, ?, 'en', 0, 'src')",
          ['${id}_s', id, gloss]);
      db.execute('INSERT INTO definition_fts VALUES (?, ?)', ['${id}_s', gloss]);
      if (frequencies) {
        for (final w in [lemma, if (traditional != null) traditional]) {
          db.execute('INSERT OR REPLACE INTO word_frequency VALUES '
              "('zh', ?, ?)", [w, zipf]);
        }
      }
    }
    db.execute('COMMIT');
  } finally {
    db.dispose();
  }
}

/// Simplified and Traditional characters that differ, none of whose
/// Traditional forms is also a Simplified character of the list.
const _scriptPairs = {
  '学': '學', '习': '習', '国': '國', '语': '語', '汉': '漢', '书': '書',
  '车': '車', '门': '門', '东': '東', '马': '馬', '鱼': '魚', '鸟': '鳥',
};

/// A Word of [writeRandomChineseRelease]: its lexeme ids (homographs share
/// the lemma) and both spellings.
typedef ChineseWord = ({
  List<String> lexemeIds,
  String simplified,
  String traditional,
});

/// Writes a random Chinese release (chinese-language Property ZH4): Words
/// of one to three characters of a fixed list whose Traditional spelling
/// differs, some with two lexemes (two readings), each lexeme with its
/// Traditional and pinyin forms, one sense and a `word_frequency` row.
Future<List<ChineseWord>> writeRandomChineseRelease(File file, int seed) async {
  final rnd = Random(seed);
  for (final suffix in ['', '-journal']) {
    final f = File('${file.path}$suffix');
    if (f.existsSync()) f.deleteSync();
  }
  final kdb = KnowledgeDatabase(NativeDatabase(file,
      setup: (raw) => raw.execute('PRAGMA synchronous = OFF')));
  await kdb.customSelect('SELECT 1').get();
  await kdb.close();
  final chars = _scriptPairs.keys.toList();
  final byLemma = <String, ChineseWord>{};
  for (var i = 0, count = 1 + rnd.nextInt(10); i < count; i++) {
    final s = [
      for (var c = 0, len = 1 + rnd.nextInt(3); c < len; c++)
        chars[rnd.nextInt(chars.length)],
    ];
    final lemma = s.join();
    final w = byLemma.putIfAbsent(
        lemma,
        () => (
              lexemeIds: <String>[],
              simplified: lemma,
              traditional: s.map((c) => _scriptPairs[c]!).join(),
            ));
    if (w.lexemeIds.length < 2) w.lexemeIds.add('l_$i');
  }
  final db = sqlite.sqlite3.open(file.path);
  try {
    db.execute('PRAGMA synchronous = OFF');
    db.execute('BEGIN');
    db.execute("INSERT INTO language VALUES ('zh','Chinese')");
    db.execute('INSERT INTO source_record (id, source_name, license_id, '
        'attribution_text, language_code, import_timestamp, '
        'dataset_version, verification_status, content_origin) VALUES '
        "('src','CC-CEDICT','CC-BY-SA-4.0','CC-CEDICT contributors','zh',"
        "1,'1','unverified','imported')");
    db.execute('CREATE TABLE word_frequency (language_code TEXT NOT NULL, '
        'word TEXT NOT NULL, zipf REAL, PRIMARY KEY (language_code, word)) '
        'WITHOUT ROWID');
    for (final w in byLemma.values) {
      final zipf = rnd.nextBool() ? null : (100 + rnd.nextInt(600)) / 100;
      for (final t in [w.simplified, w.traditional]) {
        db.execute("INSERT INTO word_frequency VALUES ('zh', ?, ?)", [t, zipf]);
      }
      for (final (k, id) in w.lexemeIds.indexed) {
        db.execute("INSERT INTO lexeme VALUES (?, ?, ?, 'zh', 'unknown', "
            "'src')", [id, w.simplified, w.simplified]);
        db.execute('INSERT INTO lexeme_fts VALUES (?, ?, ?)',
            [id, w.simplified, w.simplified]);
        db.execute('INSERT INTO lemma_trigram VALUES (?, ?)', [id, w.simplified]);
        db.execute("INSERT INTO lexeme_form VALUES (?, ?, ?, 'traditional')",
            ['${id}_t', id, w.traditional]);
        db.execute("INSERT INTO lexeme_form VALUES (?, ?, ?, 'romanization')",
            ['${id}_p', id, 'pinyin$k']);
        db.execute("INSERT INTO word_sense VALUES (?, ?, ?, 'en', 0, 'src')",
            ['${id}_s', id, 'sense $k']);
        db.execute('INSERT INTO definition_fts VALUES (?, ?)',
            ['${id}_s', 'sense $k']);
      }
    }
    db.execute('COMMIT');
  } finally {
    db.dispose();
  }
  return [...byLemma.values];
}

/// Writes a random full release (format 3 schema, empty `pack_info`) to
/// [file], with lexemes in up to four languages (Chinese with Traditional
/// and pinyin forms), senses, forms,
/// translations at sense and lexeme level, pronunciations, own examples,
/// corpus sentences linked to several lexemes, sentence translations across
/// languages, relations across languages, media, grammar links, source
/// records, a dataset release and an id remap. With [tiers] some languages
/// get a random core/ext Tier_Assignment written next to [file].
Future<RandomRelease> writeRandomRelease(File file, int seed,
    {bool tiers = true}) async {
  final rnd = Random(seed);
  for (final suffix in ['', '-journal']) {
    final f = File('${file.path}$suffix');
    if (f.existsSync()) f.deleteSync();
  }
  final kdb = KnowledgeDatabase(NativeDatabase(file,
      setup: (raw) => raw.execute('PRAGMA synchronous = OFF')));
  await kdb.customSelect('SELECT 1').get();
  await kdb.close();

  final db = sqlite.sqlite3.open(file.path);
  final tierLines = <String>[];
  try {
    db.execute('PRAGMA synchronous = OFF');
    db.execute('BEGIN');
    final langs = (['en', 'vi', 'de', 'zh']..shuffle(rnd))
        .sublist(0, 1 + rnd.nextInt(4))
      ..sort();
    for (final l in {...langs, 'fr'}.toList()..sort()) {
      db.execute('INSERT INTO language VALUES (?, ?)', [l, l]);
    }
    db.execute("INSERT INTO dataset_release VALUES ('r1', 'digest', 0)");

    var n = 0;
    // Identifiers get a random prefix so that their order differs from the
    // insertion order.
    String id(String kind) =>
        '${kind}_${rnd.nextInt(1 << 16).toRadixString(16).padLeft(4, '0')}_${n++}';
    const licenses = ['CC-BY-SA-4.0', 'CC0-1.0', 'CC-BY-2.0-FR'];
    String source(String lang) {
      final s = id('src');
      final name = rnd.nextBool() ? 'dict' : 'tatoeba';
      final license = licenses[rnd.nextInt(licenses.length)];
      db.execute(
          'INSERT INTO source_record VALUES (?, ?, ?, ?, ?, 0, ?, ?, ?, ?)', [
        s,
        name,
        license,
        // Dictionary records share one text per license (stored once in a
        // format 4 pack); sentences name their own author.
        name == 'dict' ? 'Dictionary, $license' : 'Attribution $s',
        lang,
        'd1',
        'unverified',
        'imported',
        '[]',
      ]);
      return s;
    }

    String pick(List<String> xs) => xs[rnd.nextInt(xs.length)];
    final lexemes = <String, List<String>>{};
    final senses = <String>[];
    final allLexemes = <String>[];
    for (final lang in langs) {
      final ids = lexemes[lang] = [];
      for (var i = 0, count = 1 + rnd.nextInt(8); i < count; i++) {
        final lex = id('lex');
        final lemma = pick(lang == 'zh' ? _zhPool : _lemmaPool);
        ids.add(lex);
        allLexemes.add(lex);
        db.execute('INSERT INTO lexeme VALUES (?, ?, ?, ?, ?, ?)', [
          lex,
          lemma,
          _folded(lemma),
          lang,
          pick(['noun', 'verb', 'adj']),
          source(lang),
        ]);
        db.execute(
            'INSERT INTO lexeme_fts (stable_id, lemma, folded_lemma) '
            'VALUES (?, ?, ?)',
            [lex, lemma, _folded(lemma)]);
        db.execute('INSERT INTO lemma_trigram (stable_id, lemma) VALUES (?, ?)',
            [lex, lemma]);
        final forms = <String>[];
        for (var f = 0, c = rnd.nextInt(3); f < c; f++) {
          final form = id('form');
          forms.add(form);
          // Chinese: the Traditional spelling and pinyin (chinese-language
          // D1, D3).
          final traditional = _traditional[lemma];
          final (text, kind) = lang != 'zh'
              ? ('${lemma}s$f', pick(['inflection', 'variant']))
              : f == 0 && traditional != null
                  ? (traditional, 'traditional')
                  : ('pinyin$f', 'romanization');
          db.execute('INSERT INTO lexeme_form VALUES (?, ?, ?, ?)',
              [form, lex, text, kind]);
        }
        for (var p = 0, c = rnd.nextInt(3); p < c; p++) {
          final onForm = forms.isNotEmpty && rnd.nextBool();
          db.execute('INSERT INTO pronunciation VALUES (?, ?, ?, ?, ?, ?, ?)', [
            id('pron'),
            onForm ? null : lex,
            onForm ? pick(forms) : null,
            pick(['/a/', '/b/', '']),
            rnd.nextBool() ? 'US' : null,
            null,
            source(lang),
          ]);
        }
        for (var s = 0, c = rnd.nextInt(4); s < c; s++) {
          final sense = id('sense');
          senses.add(sense);
          final def = 'definition ${pick(_lemmaPool)} $s';
          db.execute('INSERT INTO word_sense VALUES (?, ?, ?, ?, ?, ?)',
              [sense, lex, def, pick(langs), rnd.nextInt(3), source(lang)]);
          db.execute(
              'INSERT INTO definition_fts (stable_id, definition_text) '
              'VALUES (?, ?)',
              [sense, def]);
          for (var t = 0, c2 = rnd.nextInt(3); t < c2; t++) {
            final tid = id('tr');
            final text = pick(_lemmaPool);
            db.execute('INSERT INTO translation VALUES (?, ?, ?, 0, ?, ?, ?, ?)',
                [tid, sense, rnd.nextBool() ? lex : null, text, _folded(text),
                  pick([...langs, 'fr']), source(lang)]);
            db.execute(
                'INSERT INTO translation_fts (stable_id, target_text, '
                'folded_text) VALUES (?, ?, ?)',
                [tid, text, _folded(text)]);
          }
          if (rnd.nextInt(3) == 0) {
            db.execute('INSERT INTO example_sentence VALUES (?, ?, NULL, ?, ?, ?)',
                [id('ex'), sense, 'Sense example $s of $lemma', lang,
                  source(lang)]);
          }
          if (rnd.nextInt(4) == 0) {
            db.execute('INSERT INTO grammar_link VALUES (?, ?)',
                [sense, 'g${rnd.nextInt(3)}']);
          }
        }
        if (rnd.nextInt(3) == 0) {
          final tid = id('tr');
          final text = pick(_lemmaPool);
          db.execute('INSERT INTO translation VALUES (?, NULL, ?, 1, ?, ?, ?, ?)',
              [tid, lex, text, _folded(text), pick([...langs, 'fr']),
                source(lang)]);
          db.execute(
              'INSERT INTO translation_fts (stable_id, target_text, '
              'folded_text) VALUES (?, ?, ?)',
              [tid, text, _folded(text)]);
        }
        if (rnd.nextInt(3) == 0) {
          db.execute('INSERT INTO example_sentence VALUES (?, NULL, ?, ?, ?, ?)',
              [id('ex'), lex, 'Lexeme example of $lemma', lang, source(lang)]);
        }
      }
      if (tiers && rnd.nextBool()) {
        final core = [for (final l in ids) if (rnd.nextBool()) l];
        for (final l in core) {
          tierLines.add('$l\tcore');
        }
        for (final l in ids) {
          if (!core.contains(l) && rnd.nextBool()) tierLines.add('$l\text');
        }
      }
    }

    // Relations, possibly across tiers and languages (Soft_References).
    for (final from in allLexemes) {
      if (rnd.nextInt(3) == 0) {
        db.execute('INSERT INTO word_relation VALUES (?, ?, ?, ?, ?)', [
          id('rel'),
          from,
          pick(allLexemes),
          pick(['synonym', 'antonym', 'related']),
          source('en'),
        ]);
      }
    }

    // Corpus sentences linked to one to three lexemes of their language.
    final corpus = <String>[];
    for (final lang in langs) {
      for (var i = 0, c = rnd.nextInt(6); i < c; i++) {
        final ex = id('cs');
        corpus.add(ex);
        db.execute('INSERT INTO example_sentence VALUES (?, NULL, NULL, ?, ?, ?)',
            [ex, 'Corpus $i ${pick(_lemmaPool)}', lang, source(lang)]);
        final targets = (List.of(lexemes[lang]!)..shuffle(rnd))
            .take(1 + rnd.nextInt(3));
        for (final (rank, lex) in targets.indexed) {
          db.execute('INSERT INTO example_link VALUES (?, ?, ?)',
              [ex, lex, rank + 1]);
        }
      }
    }
    for (var i = 0, c = corpus.length; i < c; i++) {
      final a = pick(corpus), b = pick(corpus);
      if (a != b) {
        db.execute('INSERT OR IGNORE INTO example_translation VALUES (?, ?)',
            [a, b]);
      }
    }

    // Media on a few lexemes and senses.
    final owners = [...allLexemes, ...senses];
    for (var i = 0, c = rnd.nextInt(3); i < c; i++) {
      final m = id('media');
      db.execute('INSERT INTO media_asset VALUES (?, ?, ?, ?, ?)',
          [m, 'image', 'CC0-1.0', 'Media $m', 'ref']);
      db.execute('INSERT OR IGNORE INTO media_link VALUES (?, ?)',
          [pick(owners), m]);
    }

    // An id remap onto existing lexemes and senses.
    for (var i = 0, c = rnd.nextInt(3); i < c; i++) {
      db.execute("INSERT INTO id_remap VALUES (?, ?, 'r1')",
          ['old_$i', pick(owners)]);
    }
    db.execute('COMMIT');
  } finally {
    db.dispose();
  }

  File? tierFile;
  if (tierLines.isNotEmpty) {
    tierFile = File('${file.path}.tiers.tsv')
      ..writeAsStringSync('${tierLines.join('\n')}\n');
  }
  return RandomRelease(file, tierFile, const [..._lemmaPool, ..._zhPool]);
}
