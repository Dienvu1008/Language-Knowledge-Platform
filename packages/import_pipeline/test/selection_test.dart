import 'dart:convert';
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

import 'support/tatoeba_support.dart';

/// Selector unit tests (vocabulary-selection tasks 3.1 to 3.3, 4.1).
Map<String, Object?> _e(String word, String pos, String lang,
        {List<String> tags = const [], String? formOf}) =>
    {
      'word': word,
      'pos': pos,
      'lang_code': lang,
      'senses': [
        if (formOf == null)
          {'glosses': ['sense of $word'], if (tags.isNotEmpty) 'tags': tags}
        else
          {
            'glosses': ['form of $formOf'],
            'tags': ['form-of', 'past'],
            'form_of': [
              {'word': formOf}
            ],
          },
      ],
      if (word == 'house')
        'translations': [
          {'lang_code': 'vi', 'word': 'nhà'}
        ],
    };

final _entries = [
  _e('the', 'det', 'en'),
  _e('house', 'noun', 'en'),
  _e('run', 'verb', 'en'),
  _e('ran', 'verb', 'en', formOf: 'run'),
  _e('aardvark', 'noun', 'en'),
  _e('thou', 'pron', 'en', tags: ['archaic']),
  _e('Paris', 'name', 'en'),
  _e('zebra', 'noun', 'en'),
  _e('look up', 'verb', 'en'),
  _e('look', 'verb', 'en'),
  _e('up', 'adv', 'en'),
  _e('nhà', 'noun', 'vi'),
  _e('xe đạp', 'noun', 'vi'),
  _e('xe', 'noun', 'vi'),
  _e('đạp', 'verb', 'vi'),
  _e('ngôi', 'noun', 'vi'),
];

void main() {
  late Directory tmp;
  late File release;
  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_select_');
    final dump = File('${tmp.path}/d.jsonl')
      ..writeAsStringSync(_entries.map(jsonEncode).join('\n'));
    final tatoeba = writeTatoeba(Directory('${tmp.path}/t'), const [
      (2, 'eng', 'Look up the house.', 'a'),
      (4, 'eng', 'Look up the house.', 'a'),
      (6, 'eng', 'Look up the zebra.', 'a'),
      (8, 'eng', 'Look up the house.', 'a'),
      (1, 'eng', 'The house ran.', 'a'),
      (3, 'eng', 'Aardvark!', 'a'),
      (10, 'vie', 'Xe đạp ở nhà.', 'b'),
      (12, 'vie', 'Xe đạp ở nhà.', 'b'),
      (14, 'vie', 'Xe đạp ở nhà.', 'b'),
      (11, 'vie', 'Ngôi nhà.', 'b'),
    ], const [
      (2, 10),
      (1, 11)
    ]);
    final r = await StreamingImportPipeline(
      licenseManifest: SourceLicenseManifest(
          const {kaikkiSourceName: kaikkiLicenseEntry, 'tatoeba': tatoebaLicenseEntry}),
      publishConfig: PublishConfig(
          outputDirectory: Directory('${tmp.path}/release'),
          version: 'v1',
          publishedAt: DateTime.utc(2026, 12, 11)),
      mergeLexemes: true,
    ).run(adapters: [
      KaikkiAdapter(entryLanguages: {'en', 'vi'}, targetLanguages: {'vi', 'en'}),
      tatoeba,
    ], configs: {
      kaikkiSourceName: SourceConfig(
          sourceName: kaikkiSourceName,
          datasetVersion: 'd1',
          languageCode: LanguageCode('en'),
          importTimestamp: DateTime.utc(2026, 12, 11),
          inputPath: dump.path),
      'tatoeba': configFor('tatoeba', 'en'),
    });
    release = r.published.databaseFile;

    File('${tmp.path}/large_en.msgpack.gz').writeAsBytesSync(gzip.encode(
        encodeCbpack([
      for (var i = 0; i < 700; i++)
        switch (i) {
          300 => ['the'],
          400 => ['house', 'up'],
          420 => ['look', 'run'],
          500 => ['paris'],
          520 => ['thou'],
          600 => ['zebra'],
          _ => <String>[],
        },
    ])));
    File('${tmp.path}/small_vi.msgpack.gz').writeAsBytesSync(gzip.encode(
        encodeCbpack([
      for (var i = 0; i < 700; i++)
        switch (i) {
          350 => ['ở'],
          450 => ['nhà', 'xe'],
          550 => ['đạp'],
          _ => <String>[],
        },
    ])));
    File('${tmp.path}/ngsl.csv').writeAsStringSync('Lemma,Rank\nzebra,1\n');
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  Map<String, Object?> config({String license = 'CC-BY-SA-4.0'}) => {
        'languages': {
          'en': {
            'coreSize': 4,
            'maxWords': 10,
            'frequency': [
              {
                'type': 'wordfreq',
                'file': '${tmp.path}/large_en.msgpack.gz',
                'license': license,
                'attribution': 'wordfreq',
              }
            ],
            'curated': [
              {
                'file': '${tmp.path}/ngsl.csv',
                'license': 'CC-BY-SA-4.0',
                'attribution': 'NGSL',
              }
            ],
            'corpus': {
              'files': ['${tmp.path}/t/sentences.tsv'],
              'tatoebaLanguage': 'eng',
              'minCount': 2,
              'license': 'CC-BY-2.0-FR',
              'attribution': 'Tatoeba',
            },
          },
          'vi': {
            'coreSize': 2,
            'maxWords': 100,
            'frequency': [
              {
                'type': 'wordfreq-syllables',
                'file': '${tmp.path}/small_vi.msgpack.gz',
                'perSyllablePenalty': 0.5,
                'license': 'CC-BY-SA-4.0',
                'attribution': 'wordfreq',
              }
            ],
            'translationBonus': {'from': 'en', 'bonus': 3.0},
            'corpus': {
              'files': ['${tmp.path}/t/sentences.tsv'],
              'tatoebaLanguage': 'vie',
              'minCount': 2,
              'license': 'CC-BY-2.0-FR',
              'attribution': 'Tatoeba',
            },
          },
        },
      };

  Map<String, LanguageSelection> select(String name,
      {Map<String, Object?>? cfg}) {
    final c = File('${tmp.path}/$name.json')
      ..writeAsStringSync(jsonEncode(cfg ?? config()));
    return runSelection(
        release: release,
        metadata: File('${release.parent.path}/$releaseMetadataFileName'),
        configPath: c,
        out: Directory('${tmp.path}/$name'));
  }

  test('cBpack round trip and header check', () {
    final m = decodeCbpack(encodeCbpack([
      [],
      ['a', 'b'],
      ['c'],
    ]));
    expect(m, {'a': 8.99, 'b': 8.99, 'c': 8.98});
    expect(() => decodeCbpack([0x91, 0x01]), throwsFormatException);
  });

  test('a curated list saved as Windows-1252 is read',
      () {
    final f = File('${tmp.path}/latin.csv')
      ..writeAsBytesSync([...latin1.encode('Word,Rank\ncaf\u00e9,1\nzebra,2\n')]);
    expect(
        readCuratedList(SelectionSource('curated', [f.path], 'CC-BY-SA-4.0', 'x')),
        ['Word', 'café', 'zebra']);
  });

  test('a deck with several headwords per cell is cleaned', () {
    final f = File('${tmp.path}/dib.tsv')
      ..writeAsStringSync([
        'DIB1\tbye\t\tauf Wiedersehen!, tschüss! (inf.)\tx',
        'DIB2\tstudent\t\tder Student, die Studentin\tich bin Student',
        'DIB3\tmy name is\t\tich heiße ...\t',
        'DIB4\tbe\t\tsein\t',
      ].join('\n'));
    final list = readCuratedList(SelectionSource(
        'curated', [f.path], 'CC-BY-SA-4.0', 'Deutsch im Blick', {
      'column': 3,
      'listSeparator': ', ',
      'stripPrefixes': ['der', 'die', 'das'],
      'cleanup': true,
    }));
    expect(list, [
      'auf Wiedersehen',
      'tschüss',
      'Student',
      'Studentin',
      'ich heiße',
      'sein',
    ]);
  });

  test('licenses: NC and ND are rejected', () {
    expect(isAllowedLicense('CC-BY-SA-4.0'), isTrue);
    expect(isAllowedLicense('CC0-1.0'), isTrue);
    expect(isAllowedLicense('CC-BY-NC-4.0'), isFalse);
    expect(isAllowedLicense('CC-BY-NC-SA-4.0'), isFalse);
    expect(isAllowedLicense('CC-BY-ND-4.0'), isFalse);
    expect(isAllowedLicense('Proprietary'), isFalse);
    expect(() => select('nc', cfg: config(license: 'CC-BY-NC-4.0')),
        throwsFormatException);
  });

  test('scores, penalties and tiers for English', () {
    final en = select('main')['en']!;
    // Curated "zebra" first in core, then by Score.
    final core = [
      for (final e in en.tiers.entries)
        if (e.value == Tier.core) e.key,
    ];
    // "the" and "house" take their corpus value; "look" is consumed by
    // "look up" in the corpus, so "up" (wordfreq 5.0) beats it.
    expect(core.toSet(), {'zebra', 'the', 'house', 'up'});
    expect(en.scores['the']!.signal, 'corpus');
    expect(en.tiers['ran'], Tier.none, reason: 'form-of only');
    expect(en.scores['thou']!.score, closeTo(9 - 5.2 - 1.5, 1e-9),
        reason: 'archaic is demoted');
    expect(en.scores['Paris']!.score, closeTo(9 - 5.0 - 1.0, 1e-9),
        reason: 'proper noun penalty');
    expect(en.scores['aardvark']!.signal, 'none');
    expect(en.tiers['aardvark'], Tier.ext,
        reason: 'unscored words rank last but fit in maxWords');
    // "look up": corpus seen 3 times (even ids), bounded by its components.
    expect(en.scores['look up']!.signal, 'corpus');
    expect(en.scores['look up']!.score!,
        lessThanOrEqualTo(9 - 4.2 - 1 + 1e-9));
    final report = en.report;
    expect((report['tiers'] as Map)['core'], containsPair('words', 4));
    expect((report['coverage'] as Map)['tokens'], 4);
  });

  test('phrase entries are demoted by part of speech', () {
    const rules = SelectionRules(demotePartsOfSpeech: {'phrase', 'proverb'});
    final phrase = WordInfo(
        word: 'what is her name', lexemeIds: ['a'], partsOfSpeech: {'phrase'});
    final mixed = WordInfo(
        word: 'look out', lexemeIds: ['b'], partsOfSpeech: {'phrase', 'verb'});
    expect(scoreWord(phrase, {'wordfreq': 4.0}, rules).score, 3.0);
    expect(scoreWord(mixed, {'wordfreq': 4.0}, rules).score, 4.0);
  });

  test('proper nouns enter core only when curated or frequent enough', () {
    WordInfo w(String word, {bool name = false}) =>
        WordInfo(word: word, lexemeIds: [word], hasProperNoun: name);
    final words = {
      for (final x in [
        w('London', name: true),
        w('Brunswick', name: true),
        w('Paris', name: true),
        w('alloy'),
        w('beaver'),
        w('cavity'),
      ])
        x.word: x,
    };
    final scores = <String, Scored>{
      'London': (score: 5.2, signal: 'wordfreq'),
      'Brunswick': (score: 3.8, signal: 'wordfreq'),
      'Paris': (score: 3.0, signal: 'wordfreq'),
      'alloy': (score: 3.6, signal: 'wordfreq'),
      'beaver': (score: 3.6, signal: 'wordfreq'),
      'cavity': (score: 3.5, signal: 'wordfreq'),
    };
    const rules = SelectionRules(
        coreSize: 4, maxWords: 5, properNounCoreMinScore: 4.5);
    final tiers = assignTiers(words, scores, ['Paris'], rules);
    expect(tiers['Paris'], Tier.core, reason: 'curated');
    expect(tiers['London'], Tier.core);
    expect(tiers['alloy'], Tier.core);
    expect(tiers['beaver'], Tier.core);
    // Kept out of core, Brunswick still leads ext by its Score.
    expect(tiers['Brunswick'], Tier.ext);
    expect(tiers['cavity'], Tier.none);
    // Without the rule, Brunswick is core.
    expect(
        assignTiers(words, scores, ['Paris'],
            const SelectionRules(coreSize: 4, maxWords: 5))['Brunswick'],
        Tier.core);
  });

  test('equal Scores are ordered by the tie-break keys, then code point', () {
    final words = {
      for (final x in ['a', 'b', 'c'])
        x: WordInfo(word: x, lexemeIds: [x]),
    };
    final scores = <String, Scored>{
      for (final x in ['a', 'b', 'c']) x: (score: 4.45, signal: 's'),
    };
    const rules = SelectionRules(coreSize: 1, maxWords: 2);
    final tiers = assignTiers(words, scores, const [], rules, tieBreak: {
      'a': [0, 4.9],
      'b': [0, 5.5],
      'c': [3.2, 4.9],
    });
    expect(tiers, {'c': Tier.core, 'b': Tier.ext, 'a': Tier.none});
    expect(assignTiers(words, scores, const [], rules)['a'], Tier.core);
  });

  test('a phrase needs phraseMinCount corpus hits', () {
    final cfg = config();
    final en = (cfg['languages'] as Map)['en'] as Map<String, Object?>;
    (en['corpus'] as Map<String, Object?>)['phraseMinCount'] = 5;
    final r = select('phrase', cfg: cfg)['en']!;
    // "look up" is seen fewer than 5 times: no corpus signal, so its
    // component bound minus 1 (D5).
    expect(r.scores['look up']!.signal, 'wordfreq');
    expect(r.scores['look up']!.score, closeTo(9 - 4.2 - 1 - 1, 1e-9));
    expect(r.scores['the']!.signal, 'corpus');
  });

  test('Vietnamese: syllables, translation bonus, corpus', () {
    final vi = select('main')['vi']!;
    expect(vi.scores['xe đạp']!.signal, 'corpus');
    // Corpus: 3 of 12 tokens, Zipf log10(0.25e9); plus the bonus for
    // translating the English core word "house".
    expect(vi.scores['nhà']!.score, closeTo(8.39794 + 3.0, 1e-4));
    expect(vi.scores['xe']!.signal, 'wordfreq-syllables');
    expect(vi.scores['ngôi']!.signal, 'none');
    expect(vi.tiers['nhà'], Tier.core);
    expect((vi.report['signals'] as Map)['translationBonus'], 1);
  });

  test('outputs are deterministic and split with tier none', () async {
    select('a');
    select('b');
    for (final f in [
      'tiers.tsv',
      'selection_en.json',
      'selection_vi.json',
      'selection_sources.json',
      'selection_report.md',
    ]) {
      expect(File('${tmp.path}/b/$f').readAsStringSync(),
          File('${tmp.path}/a/$f').readAsStringSync(),
          reason: f);
    }
    final tiers = File('${tmp.path}/a/tiers.tsv');
    final sources = jsonDecode(
        File('${tmp.path}/a/selection_sources.json').readAsStringSync()) as Map;
    final split = await splitRelease(SplitConfig(
      release: release,
      outputDirectory: Directory('${tmp.path}/packs'),
      version: 'p',
      tierAssignment: tiers,
      defaultTier: null,
      sources: {
        for (final e in sources.entries) '${e.key}': e.value as List<Object?>,
      },
    ));
    expect(split.ok, isTrue);
    expect([for (final p in split.packs) p.info.packId],
        ['en-core', 'en-ext', 'vi-core', 'vi-ext']);
    final db = sqlite.sqlite3.open(split.packs.first.file.path,
        mode: sqlite.OpenMode.readOnly);
    addTearDown(db.dispose);
    expect(
        db.select("SELECT count(*) FROM lexeme WHERE lemma = 'ran'")
            .first
            .columnAt(0),
        0);
    expect(split.packs.first.manifest['sources'], isNotEmpty);
    final diff = compareSplit(release, [for (final p in split.packs) p.file],
        selection: tiers);
    for (final e in diff.entries) {
      expect(e.value, (missing: 0, extra: 0), reason: e.key);
    }
  });

  test('Chinese: the matcher counts segmented Words, Traditional forms too',
      () {
    const lemmas = ['研究', '研究生', '生命', '起源', '学习'];
    final forms = {
      '學習': {'学习'},
    };
    const zipf = {'研究': 5.0, '研究生': 4.0, '生命': 4.8, '起源': 4.0, '学习': 5.2};
    final known = {...lemmas, ...forms.keys};
    final matcher = WordMatcher(lemmas, forms,
        tokenizer: ChineseStrategy(ChineseSegmenter(
            isWord: known.contains,
            zipf: (w) => zipf[w] ?? zipf[forms[w]?.first])));
    final seen = <String>[];
    final (tokens, matched) =
        matcher.scan('研究生命起源', (w, _) => seen.addAll(w));
    expect(seen, ['研究', '生命', '起源']);
    expect((tokens, matched), (3, 3));
    seen.clear();
    expect(matcher.scan('學習。', (w, _) => seen.addAll(w)), (1, 1));
    expect(seen, ['学习']);
  });
}
