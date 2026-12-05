import 'dart:convert';
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

Map<String, Object?> _entry(
  String word, {
  String lang = 'vi',
  List<String> glosses = const ['a meaning'],
  List<Map<String, Object?>> sounds = const [],
  List<Map<String, Object?>> translations = const [],
}) =>
    {
      'word': word,
      'lang_code': lang,
      'pos': 'noun',
      'senses': [
        for (final g in glosses)
          {
            'glosses': [g],
          },
      ],
      'sounds': sounds,
      'translations': translations,
    };

List<String> _types(List<RawRecord> rs) => [for (final r in rs) r.entityType];

void main() {
  group('Hán/Nôm filtering', () {
    final adapter = KaikkiAdapter(targetLanguages: {'en'});

    test('drops entries whose headword contains Han characters', () {
      expect(adapter.mapEntry(_entry('車踏')), isEmpty);
      expect(adapter.mapEntry(_entry('𪛐')), isEmpty);
      expect(adapter.mapEntry(_entry('xe đạp')), isNotEmpty);
    });

    test('drops Sino-Vietnamese reading senses and keeps the others', () {
      final rs = adapter.mapEntry(_entry('cát',
          glosses: ['Sino-Vietnamese reading of 割', 'sand']));
      final senses = rs.where((r) => r.entityType == EntityTypes.wordSense);
      expect(senses.map((r) => r.fields['definitionText']), ['sand']);
      expect(senses.single.fields['senseOrder'], 0);
    });

    test('drops an entry whose only senses are Han reading pointers', () {
      expect(
          adapter.mapEntry(_entry('thập', glosses: ['Sino-Vietnamese reading of 十'])),
          isEmpty);
    });

    test('drops translations written in Han characters', () {
      final rs = adapter.mapEntry(_entry('máy tính', translations: [
        {'lang_code': 'en', 'word': 'computer'},
        {'lang_code': 'en', 'word': '電腦'},
      ]));
      expect(
          rs
              .where((r) => r.entityType == EntityTypes.translation)
              .map((r) => r.fields['targetText']),
          ['computer']);
    });

    test('can be turned off', () {
      final keep = KaikkiAdapter(excludeHanLemmas: false);
      expect(keep.mapEntry(_entry('車踏')), isNotEmpty);
    });
  });

  test('entryLanguages keeps only the listed entry languages', () {
    final adapter = KaikkiAdapter(entryLanguages: {'vi', 'en'});
    expect(adapter.mapEntry(_entry('maison', lang: 'fr')), isEmpty);
    expect(adapter.mapEntry(_entry('house', lang: 'en')), isNotEmpty);
    expect(adapter.mapEntry(_entry('nhà')), isNotEmpty);
  });

  test('definitionLanguageCode is written on every sense', () {
    final adapter = KaikkiAdapter(definitionLanguageCode: 'vi');
    final rs = adapter.mapEntry(_entry('house', lang: 'en', glosses: ['ngôi nhà']));
    final sense = rs.firstWhere((r) => r.entityType == EntityTypes.wordSense);
    expect(sense.fields['definitionLanguageCode'], 'vi');
  });

  test('Vietnamese dialect sound tags become region names', () {
    final adapter = KaikkiAdapter();
    final rs = adapter.mapEntry(_entry('mèo', sounds: [
      {'ipa': '[mɛw˨˩]', 'tags': ['Hà-Nội']},
      {'ipa': '[mɛw˦˩]', 'tags': ['Huế']},
      {'ipa': '[mɛw˨˩˨]', 'tags': ['Saigon']},
    ]));
    final regions = [
      for (final r in rs)
        if (r.entityType == EntityTypes.pronunciation) r.fields['region'],
    ];
    expect(regions, ['Hà Nội', 'Huế', 'Sài Gòn']);
  });

  group('fromOptions', () {
    test('reads every option', () {
      final a = KaikkiAdapter.fromOptions(const {
        'sourceName': 'kaikki-viwiktionary',
        'targetLanguages': ['en'],
        'entryLanguages': ['vi', 'en'],
        'definitionLanguageCode': 'vi',
        'excludeHanLemmas': false,
      });
      expect(a.sourceName, 'kaikki-viwiktionary');
      expect(a.targetLanguages, {'en'});
      expect(a.entryLanguages, {'vi', 'en'});
      expect(a.definitionLanguageCode, 'vi');
      expect(a.excludeHanLemmas, isFalse);
    });

    test('defaults match the plain constructor', () {
      final a = KaikkiAdapter.fromOptions(const {});
      expect(a.sourceName, kaikkiSourceName);
      expect(a.targetLanguages, {'vi'});
      expect(a.entryLanguages, isNull);
      expect(a.definitionLanguageCode, 'en');
      expect(a.excludeHanLemmas, isTrue);
    });

    test('null targetLanguages keeps every language', () {
      expect(KaikkiAdapter.fromOptions(const {'targetLanguages': null})
          .targetLanguages, isNull);
    });

    test('rejects a malformed list option', () {
      expect(() => KaikkiAdapter.fromOptions(const {'entryLanguages': 'vi'}),
          throwsFormatException);
    });
  });

  test('options.inputPaths reads several files as one source, in order',
      () async {
    final tmp = Directory.systemTemp.createTempSync('lkp_kaikki_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final en = File('${tmp.path}/en.jsonl')
      ..writeAsStringSync('${jsonEncode(_entry('house', lang: 'en'))}\n');
    final vi = File('${tmp.path}/vi.jsonl')
      ..writeAsStringSync('${jsonEncode(_entry('nhà'))}\n'
          '${jsonEncode(_entry('nhà'))}\n');
    final rs = await KaikkiAdapter()
        .read(SourceConfig(
          sourceName: kaikkiSourceName,
          datasetVersion: 'd',
          languageCode: LanguageCode('en'),
          importTimestamp: DateTime.utc(2026),
          options: {
            'inputPaths': [en.path, vi.path],
          },
        ))
        .toList();
    expect(
        [
          for (final r in rs)
            if (r.entityType == EntityTypes.lexeme) r.sourceRecordKey,
        ],
        ['en/house/noun', 'vi/nhà/noun', 'vi/nhà/noun~2']);
  });

  test('records carry no pronunciation when the sound has no IPA', () {
    final rs = KaikkiAdapter().mapEntry(_entry('nhà', sounds: [
      {'tags': ['Hà-Nội']},
    ]));
    expect(_types(rs), isNot(contains(EntityTypes.pronunciation)));
  });
}