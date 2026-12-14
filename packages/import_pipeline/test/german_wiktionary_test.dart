import 'package:import_pipeline/import_pipeline.dart';
import 'package:test/test.dart';

/// German Wiktionary entries (german-language task 1.2): translations point
/// at numbered senses and hold several renderings in one item.
Map<String, Object?> _anrufen() => {
      'word': 'anrufen',
      'pos': 'verb',
      'pos_title': 'Verb',
      'lang_code': 'de',
      'senses': [
        {
          'glosses': [
            'auf sich aufmerksam machen, indem man ruft; jemanden namentlich rufen'
          ],
          'tags': ['transitive'],
          'sense_index': '1',
        },
        {
          'glosses': ['mit jemandem telefonisch in Verbindung treten'],
          'sense_index': '3',
        },
      ],
      'translations': [
        {
          'sense': 'transitiv: auf sich aufmerksam machen, indem man ruft',
          'word': 'call , to challenge',
          'lang_code': 'en',
          'sense_index': '1',
        },
        {
          'sense': 'mit jemandem telefonisch in Verbindung treten',
          'word': 'call , to call up , to phone',
          'lang_code': 'en',
          'sense_index': '3',
        },
        {
          'sense': 'mit jemandem telefonisch in Verbindung treten',
          'word': 'gọi điện',
          'lang_code': 'vi',
          'sense_index': '3',
        },
        {'word': 'call ( against )', 'lang_code': 'en', 'sense_index': '9'},
        {'word': 'appeler', 'lang_code': 'fr', 'sense_index': '1'},
      ],
      'forms': [
        {'form': 'rufe an', 'tags': ['present']},
        {'form': 'rief an', 'tags': ['past']},
      ],
    };

KaikkiAdapter _german({bool split = true, bool link = true}) =>
    KaikkiAdapter.fromOptions({
      'sourceName': 'kaikki-dewiktionary',
      'entryLanguages': ['de'],
      'definitionLanguageCode': 'de',
      'targetLanguages': ['vi', 'en'],
      'splitTranslationLists': split,
      'linkBySenseIndex': link,
    });

void main() {
  List<RawRecord> translations(List<RawRecord> rs) => [
        for (final r in rs)
          if (r.entityType == EntityTypes.translation) r,
      ];

  test('translations attach to the numbered sense and are split', () {
    final records = _german().mapEntry(_anrufen());
    final senses = [
      for (final r in records)
        if (r.entityType == EntityTypes.wordSense) r.sourceRecordKey,
    ];
    expect(senses, ['de/anrufen/verb#s0', 'de/anrufen/verb#s1']);
    final ts = translations(records);
    String? senseOf(String text) => ts
        .firstWhere((r) => r.fields['targetText'] == text)
        .fields['wordSenseKey'] as String?;
    expect([for (final r in ts) r.fields['targetText']], [
      'call',
      'to challenge',
      'call',
      'to call up',
      'to phone',
      'gọi điện',
      'call (against)',
    ]);
    expect(senseOf('to challenge'), 'de/anrufen/verb#s0');
    expect(senseOf('to phone'), 'de/anrufen/verb#s1');
    expect(senseOf('gọi điện'), 'de/anrufen/verb#s1');
    // Sense 9 does not exist: the translation stays on the lexeme.
    final unknown = ts.firstWhere((r) => r.fields['targetText'] == 'call (against)');
    expect(unknown.fields['lexemeKey'], 'de/anrufen/verb');
    expect(unknown.fields.containsKey('wordSenseKey'), isFalse);
    // Keys stay unique and in order.
    expect({for (final r in ts) r.sourceRecordKey}.length, ts.length);
  });

  test('without the flags an item is one translation on the lexeme', () {
    final ts = translations(
        _german(split: false, link: false).mapEntry(_anrufen()));
    expect(ts.first.fields['targetText'], 'call , to challenge');
    expect(ts.first.fields['lexemeKey'], 'de/anrufen/verb');
  });

  test('a declined form ("Deklinierte Form") is a form of its lemma', () {
    final lexeme = _german()
        .mapEntry({
          'word': 'Häuser',
          'pos': 'noun',
          'pos_title': 'Deklinierte Form',
          'lang_code': 'de',
          'senses': [
            {
              'glosses': ['Nominativ Plural des Substantivs Haus'],
              'tags': ['form-of', 'nominative', 'plural'],
              'form_of': [
                {'word': 'Haus'}
              ],
            },
            {
              'glosses': ['Genitiv Plural des Substantivs Haus'],
              'tags': ['form-of', 'genitive', 'plural'],
              'form_of': [
                {'word': 'Haus'}
              ],
            },
          ],
          'tags': ['form-of'],
        })
        .firstWhere((r) => r.entityType == EntityTypes.lexeme);
    final formOf = lexeme.fields['formOf'] as List;
    expect([for (final p in formOf) (p as List).first], ['Haus']);
    expect(lexeme.fields['formOfOnly'], isTrue);
  });

  test('adding a target language keeps the keys of the others', () {
    final entry = {
      'word': 'house',
      'pos': 'noun',
      'lang_code': 'en',
      'senses': [
        {
          'glosses': ['a building'],
          'translations': [
            {'word': 'nhà', 'lang_code': 'vi'},
            {'word': 'Haus', 'lang_code': 'de'},
            {'word': 'Gebäude', 'lang_code': 'de'},
            {'word': 'ngôi nhà', 'lang_code': 'vi'},
          ],
        },
      ],
    };
    Map<String, String> keys(Map<String, Object?> options) => {
          for (final r in KaikkiAdapter.fromOptions({
            'sourceName': 'kaikki-enwiktionary',
            ...options,
          }).mapEntry(entry))
            if (r.entityType == EntityTypes.translation)
              r.fields['targetText'] as String: r.sourceRecordKey,
        };
    final before = keys({'targetLanguages': ['vi', 'en']});
    final after = keys({
      'targetLanguages': ['vi', 'en', 'de'],
      'translationIndexLanguages': ['vi', 'en'],
    });
    expect(before, {'nhà': 'en/house/noun#t0', 'ngôi nhà': 'en/house/noun#t1'});
    expect(after, {
      ...before,
      'Haus': 'en/house/noun#tde0',
      'Gebäude': 'en/house/noun#tde1',
    });
    // Without the option the keys shift (the original scheme).
    expect(keys({'targetLanguages': ['vi', 'en', 'de']})['ngôi nhà'],
        'en/house/noun#t3');
  });

  test('multiword forms of a single word are not forms', () {
    final lexeme = _german()
        .mapEntry(_anrufen())
        .firstWhere((r) => r.entityType == EntityTypes.lexeme);
    expect(lexeme.fields.containsKey('forms'), isFalse);
  });
}
