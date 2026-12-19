@Timeout(Duration(minutes: 10))
library;

import 'dart:convert';
import 'dart:io';

import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';

/// Emoji illustrations (media tasks 2 and 3, design M4, M6, M9).
LexemeCandidate _l(String id, String lemma, String pos, [int senses = 1]) =>
    (id: id, lemma: lemma, partOfSpeech: pos, senseCount: senses);

EmojiAnnotation _a(String e, List<String> names, [List<String> kw = const []]) =>
    EmojiAnnotation(e, names, kw);

const _people = (group: 'People & Body', subgroup: 'person');
const _animals = (group: 'Animals & Nature', subgroup: 'animal-mammal');
const _flags = (group: 'Flags', subgroup: 'country-flag');

void main() {
  test('emoji keys drop variation selectors', () {
    expect(emojiKey('🐕'), '1f415');
    expect(emojiKey('☁️'), '2601');
    expect(emojiKey('👨‍🔧'), '1f468_200d_1f527');
    expect(emojiKey('🇩🇪'), '1f1e9_1f1ea');
  });

  test('exclusions: skin tones, hair, keycaps, non-emoji, components', () {
    expect(excludedReason('👋🏽', _people), 'skin tone');
    expect(excludedReason('🦰', _people), 'hair');
    expect(excludedReason('1️⃣', _people), 'keycap');
    expect(excludedReason('§', null), 'not an emoji');
    expect(excludedReason('🏻', (group: 'Component', subgroup: 'x')),
        'skin tone');
    expect(excludedReason('🐕', _animals), isNull);
  });

  test('flag countries and German heads', () {
    expect(flagCountry('flag: Germany'), 'Germany');
    expect(flagCountry('cờ: Đức'), 'Đức');
    expect(flagCountry('旗：德国'), '德国');
    expect(flagCountry('dog'), isNull);
    expect(isGermanHead('Ballon', 'Luftballon'), isTrue);
    expect(isGermanHead('Bürste', 'Zahnbürste'), isTrue);
    expect(isGermanHead('Ei', 'Eisenbahnwagen'), isFalse);
    expect(isGermanHead('Hund', 'Hund'), isFalse);
  });

  test('minifying keeps the drawing', () {
    const svg = '<?xml version="1.0"?>\n<!-- c -->\n<svg a="1">\n  '
        '<metadata>m</metadata>\n  <path d="M0 0"/>\n</svg>\n';
    expect(minifySvg(svg), '<svg a="1"><path d="M0 0"/></svg>');
  });

  test('rule M4: names to nouns, flags to proper names, homographs', () {
    final groups = {
      emojiKey('🐕'): _animals,
      emojiKey('🏜'): (group: 'Travel & Places', subgroup: 'place-geographic'),
      emojiKey('🇨🇳'): _flags,
      emojiKey('🧅'): (group: 'Food & Drink', subgroup: 'food-vegetable'),
    };
    final m = matchEmoji(
      language: 'en',
      annotations: {
        '🐕': _a('🐕', ['dog'], ['dog', 'pet']),
        '🏜': _a('🏜', ['desert']),
        '🇨🇳': _a('🇨🇳', ['flag: China']),
        '🧅': _a('🧅', ['onion']),
        '§': _a('§', ['section']),
      },
      groups: groups,
      lexemes: [
        _l('d1', 'dog', 'noun', 9),
        _l('d2', 'dog', 'verb', 3),
        _l('s1', 'desert', 'noun', 1), // what one deserves
        _l('s2', 'desert', 'noun', 4), // the dry land
        _l('c1', 'china', 'noun', 2), // porcelain
        _l('c2', 'China', 'name', 3),
        _l('o1', 'onion', 'verb', 1),
        _l('x1', 'section', 'noun', 5),
      ],
    );
    expect(m.links, [
      (lexemeId: 'c2', emoji: '🇨🇳', rank: EmojiRule.flag),
      (lexemeId: 'd1', emoji: '🐕', rank: EmojiRule.name),
      (lexemeId: 's2', emoji: '🏜', rank: EmojiRule.name),
    ]);
    expect(m.skipped, {'not an emoji': 1});
  });

  test('the head rule applies to German only, for rare keywords', () {
    final groups = {
      emojiKey('🎈'): (group: 'Activities', subgroup: 'event'),
      emojiKey('🪥'): (group: 'Objects', subgroup: 'household'),
    };
    final annotations = {
      '🎈': _a('🎈', ['Luftballon'], ['Ballon', 'Feier']),
      '🪥': _a('🪥', ['Zahnbürste'], ['Bürste']),
    };
    final lexemes = [_l('b', 'Ballon', 'noun'), _l('z', 'Bürste', 'noun')];
    expect(
        matchEmoji(
                language: 'de',
                annotations: annotations,
                groups: groups,
                lexemes: lexemes)
            .links,
        [
          (lexemeId: 'b', emoji: '🎈', rank: EmojiRule.head),
          (lexemeId: 'z', emoji: '🪥', rank: EmojiRule.head),
        ]);
    expect(
        matchEmoji(
                language: 'en',
                annotations: annotations,
                groups: groups,
                lexemes: lexemes)
            .links,
        isEmpty);
  });

  // Feature: media, Property ME1: Matching
  // **Validates: Requirements 2.1, 2.2, 2.3**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'every link satisfies a rule of M4, at most 3 per lexeme, one lexeme '
      'per lemma and part of speech, excluded emoji never appear', (seed) {
    final rnd = Random(seed);
    const words = ['dog', 'Dog', 'cat', 'ballon', 'Ballon', 'France', 'sun'];
    const emojiPool = ['🐕', '🐈', '🎈', '🇫🇷', '☀', '👋🏽', '§', '🐩', '🌞'];
    final language = ['en', 'de', 'vi'][rnd.nextInt(3)];
    final groups = <String, EmojiGroup>{
      for (final e in emojiPool)
        if (e != '§')
          emojiKey(e): e == '🇫🇷' ? _flags : _animals,
    };
    String pick(List<String> l) => l[rnd.nextInt(l.length)];
    final annotations = {
      for (final e in emojiPool)
        e: _a(
            e,
            [
              for (var i = 0, n = rnd.nextInt(3); i < n; i++)
                e == '🇫🇷' ? 'flag: ${pick(words)}' : pick(words),
            ],
            [for (var i = 0, n = rnd.nextInt(4); i < n; i++) pick(words)]),
    };
    final lexemes = [
      for (var i = 0, n = rnd.nextInt(12); i < n; i++)
        _l('l$i', pick(words), pick(['noun', 'name', 'verb']),
            rnd.nextInt(5)),
    ];
    final m = matchEmoji(
        language: language,
        annotations: annotations,
        groups: groups,
        lexemes: lexemes);
    final byId = {for (final l in lexemes) l.id: l};
    final perLexeme = <String, int>{};
    final keywordUse = <String, int>{};
    for (final e in emojiPool) {
      if (excludedReason(e, groups[emojiKey(e)]) != null) continue;
      for (final k in {for (final k in annotations[e]!.keywords) k.toLowerCase()}) {
        keywordUse[k] = (keywordUse[k] ?? 0) + 1;
      }
    }
    for (final link in m.links) {
      perLexeme[link.lexemeId] = (perLexeme[link.lexemeId] ?? 0) + 1;
      final l = byId[link.lexemeId]!;
      final a = annotations[link.emoji]!;
      expect(excludedReason(link.emoji, groups[emojiKey(link.emoji)]), isNull);
      switch (link.rank) {
        case EmojiRule.name:
          expect(l.partOfSpeech, 'noun');
          expect(a.names.map((n) => n.toLowerCase()), contains(l.lemma.toLowerCase()));
        case EmojiRule.head:
          expect(language, 'de');
          expect(l.partOfSpeech, 'noun');
          expect(
              a.keywords.any((k) =>
                  k.toLowerCase() == l.lemma.toLowerCase() &&
                  keywordUse[k.toLowerCase()]! <= maxEmojiPerKeyword &&
                  a.names.any((n) => isGermanHead(k, n))),
              isTrue);
        case EmojiRule.flag:
          expect(l.partOfSpeech, 'name');
          expect(a.names.map(flagCountry), contains(l.lemma));
        default:
          fail('unknown rank ${link.rank}');
      }
      // The linked lexeme is the best of its lemma and part of speech.
      final rivals = [
        for (final o in lexemes)
          if (o.partOfSpeech == l.partOfSpeech &&
              (l.partOfSpeech == 'name'
                  ? o.lemma == l.lemma
                  : o.lemma.toLowerCase() == l.lemma.toLowerCase()))
            o
      ];
      for (final o in rivals) {
        expect(
            o.senseCount < l.senseCount ||
                (o.senseCount == l.senseCount && l.id.compareTo(o.id) <= 0),
            isTrue);
      }
    }
    expect(perLexeme.values.every((n) => n <= maxIllustrationsPerLexeme),
        isTrue);
  });

  test('builds a media pack from a core pack and local inputs', () async {
    final tmp = Directory.systemTemp.createTempSync('lkp_media_build_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final release = File('${tmp.path}/full.sqlite');
    await writeSampleRelease(release);
    // "house" is ext in the sample; pictures go to core Words.
    final tiers = File('${tmp.path}/tiers.tsv')
      ..writeAsStringSync('${Sample.lookLexeme}\tcore\n'
          '${Sample.houseLexeme}\tcore\n');
    final packs = Directory('${tmp.path}/packs');
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: packs,
        version: 'p1',
        tierAssignment: tiers));

    final cldr = Directory('${tmp.path}/cldr/cldr-annotations-full/'
        'annotations/en')
      ..createSync(recursive: true);
    File('${cldr.path}/annotations.json').writeAsStringSync(jsonEncode({
      'annotations': {
        'identity': {'language': 'en'},
        'annotations': {
          '🏠': {'default': ['home', 'house'], 'tts': ['house']},
          '🐕': {'default': ['dog'], 'tts': ['dog']},
          '§': {'default': ['section'], 'tts': ['section']},
        },
      },
    }));
    final emojiTest = File('${tmp.path}/emoji-test.txt')
      ..writeAsStringSync('# Version: 18.0\n'
          '# group: Travel & Places\n# subgroup: place-building\n'
          '1F3E0 ; fully-qualified # 🏠 E0.6 house\n'
          '# group: Animals & Nature\n# subgroup: animal-mammal\n'
          '1F415 ; fully-qualified # 🐕 E0.7 dog\n');
    final svg = Directory('${tmp.path}/noto/2D/svg')..createSync(recursive: true);
    File('${svg.path}/emoji_u1f3e0.svg').writeAsStringSync(
        '<?xml version="1.0"?>\n<svg xmlns="http://www.w3.org/2000/svg">\n'
        '  <path d="M0 0h1"/>\n</svg>\n');

    final reports = await buildMediaPacks(
      packs: packs,
      version: 'p1',
      out: packs,
      languages: ['en'],
      inputs: (
        cldr: Directory('${tmp.path}/cldr'),
        cldrVersion: '49.0.0',
        emojiTest: emojiTest,
        noto: Directory('${tmp.path}/noto'),
        notoVersion: 'test',
      ),
    );
    final r = reports.single;
    expect(r.lexemesWithPictures, 1);
    expect(r.byRule, {'name': 1});
    expect(r.skipped, {'not an emoji': 1});
    expect(r.licenses, {'Apache-2.0': 1});
    expect(r.review.single['lemma'], 'house');

    final report = jsonDecode(
        File('${packs.path}/media_report.json').readAsStringSync()) as Map;
    expect(report['inputs'], {
      'cldr': '49.0.0',
      'emojiTest': '18.0',
      'notoEmoji': 'test',
    });
    final catalog = jsonDecode(
        File('${packs.path}/catalog.json').readAsStringSync()) as Map;
    expect([for (final p in catalog['packs'] as List) (p as Map)['packId']],
        contains('en-media'));

    final set = (await KnowledgePackSet.open(
            [for (final p in split.packs) p.file, r.pack!.file]))
        .valueOrNull!;
    try {
      final pictures = await set.illustrations(StableId(Sample.houseLexeme));
      expect(utf8.decode(pictures.single.bytes),
          '<svg xmlns="http://www.w3.org/2000/svg"><path d="M0 0h1"/></svg>');
      expect(pictures.single.credit,
          'Noto Emoji by Google, Apache License 2.0 (minified)');
      expect(pictures.single.mediaAssetId, 'noto-emoji:1f3e0');
    } finally {
      await set.close();
    }
  });
}
