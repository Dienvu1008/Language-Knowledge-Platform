import 'package:import_pipeline/import_pipeline.dart';
import 'package:test/test.dart';

/// Chinese entries of the Wiktionaries (chinese-language task 2.3), shaped
/// like the Kaikki samples of 學習, 学习 and 行 (2026-12-14).
Map<String, Object?> _xuexi() => {
      'word': '學習',
      'pos': 'verb',
      'lang_code': 'zh',
      'forms': [
        {'form': '学习', 'tags': ['Simplified-Chinese']},
      ],
      'sounds': [
        {'zh_pron': 'xuéxí', 'tags': ['Mandarin', 'Standard', 'Pinyin']},
        {'zh_pron': 'ㄒㄩㄝˊ ㄒㄧˊ', 'tags': ['Mandarin', 'Standard', 'Bopomofo']},
        {'zh_pron': 'hok⁶ zaap⁶', 'tags': ['Cantonese', 'Guangzhou', 'Jyutping']},
        {'ipa': '/ɕy̯ɛ³⁵ ɕi³⁵/', 'tags': ['Mandarin', 'Standard', 'Sinological-IPA']},
        {'ipa': '/hɔk̚² t͡saːp̚²/', 'tags': ['Cantonese', 'Sinological-IPA']},
      ],
      'senses': [
        {'glosses': ['to study; to learn; to acquire (knowledge)']},
        {'glosses': ['to follow the example of']},
      ],
    };

KaikkiAdapter _adapter() => KaikkiAdapter.fromOptions({
      'sourceName': 'kaikki-enwiktionary-zh',
      'entryLanguages': ['zh'],
      'definitionLanguageCode': 'en',
      'targetLanguages': ['vi', 'en'],
    });

void main() {
  test('the lemma is Simplified, with Traditional and pinyin forms', () {
    final rs = _adapter().mapEntry(_xuexi());
    final lexeme = rs.first;
    expect(lexeme.fields['lemma'], '学习');
    expect(lexeme.fields['pinyin'], 'xuéxí');
    expect(lexeme.fields['forms'], [
      ['學習', 'traditional'],
      ['xuéxí', 'romanization'],
    ]);
    expect(
        [for (final r in rs) if (r.entityType == EntityTypes.wordSense) r],
        hasLength(2));
    // Only the Mandarin IPA is a pronunciation.
    expect([
      for (final r in rs)
        if (r.entityType == EntityTypes.pronunciation) r.fields['ipa'],
    ], ['/ɕy̯ɛ³⁵ ɕi³⁵/']);
  });

  test('a Simplified redirect is skipped', () {
    expect(
        _adapter().mapEntry({
          'word': '学习',
          'pos': 'soft-redirect',
          'lang_code': 'zh',
          'senses': [
            {'tags': ['no-gloss']},
          ],
        }),
        isEmpty);
  });

  test('a character keeps its own spelling and the reading of its entry', () {
    final a = _adapter();
    final seen = <String>{};
    Map<String, Object?> xing(String pinyin, String gloss) => {
          'word': '行',
          'pos': 'character',
          'lang_code': 'zh',
          'sounds': [
            {'zh_pron': 'xin²', 'tags': ['Mandarin', 'Chengdu', 'Pinyin']},
            {'zh_pron': '$pinyin (x)', 'tags': ['Mandarin', 'Standard', 'Pinyin']},
          ],
          'senses': [
            {'glosses': [gloss]},
          ],
        };
    final walk = a.mapEntry(xing('xíng', 'to walk'), seenLexemeKeys: seen).first;
    final row = a.mapEntry(xing('háng', 'row'), seenLexemeKeys: seen).first;
    expect(walk.fields['lemma'], '行');
    expect(walk.fields['pinyin'], 'xíng');
    expect(walk.fields['forms'], [
      ['xíng', 'romanization'],
    ]);
    expect(row.fields['pinyin'], 'háng');
    expect(walk.sourceRecordKey, isNot(row.sourceRecordKey));
  });

  test('translations into Chinese keep Simplified Mandarin only', () {
    final a = KaikkiAdapter.fromOptions({
      'sourceName': 'kaikki-enwiktionary',
      'entryLanguages': ['en'],
      'targetLanguages': ['vi', 'zh'],
    });
    final rs = a.mapEntry({
      'word': 'study',
      'pos': 'verb',
      'lang_code': 'en',
      'senses': [
        {
          'glosses': ['to learn'],
          'translations': [
            {'lang': 'Chinese Mandarin', 'lang_code': 'zh', 'word': '學習',
              'tags': ['Traditional-Chinese']},
            {'lang': 'Chinese Mandarin', 'lang_code': 'zh', 'word': '学习',
              'tags': ['Simplified-Chinese']},
            {'lang': 'Chinese Mandarin', 'lang_code': 'zh', 'word': '念书'},
            {'lang': 'Chinese', 'lang_code': 'zh', 'word': '讀冊', 'tags': ['Hokkien']},
            {'lang': 'Chinese', 'lang_code': 'zh', 'word': 'щүәщи', 'tags': ['Dungan']},
            {'lang': 'Vietnamese', 'lang_code': 'vi', 'word': '學'},
            {'lang': 'Vietnamese', 'lang_code': 'vi', 'word': 'học'},
          ],
        },
      ],
    });
    expect([
      for (final r in rs)
        if (r.entityType == EntityTypes.translation) r.fields['targetText'],
    ], ['学习', '念书', 'học']);
  });

  test('Mandarin as "cmn" and "Traditional /Simplified" texts (trial 1)', () {
    final a = KaikkiAdapter.fromOptions({
      'sourceName': 'kaikki-enwiktionary',
      'entryLanguages': ['en'],
      'targetLanguages': ['zh'],
    });
    final rs = a.mapEntry({
      'word': 'dictionary',
      'pos': 'noun',
      'lang_code': 'en',
      'senses': [
        {
          'glosses': ['reference work'],
          'translations': [
            {'lang': 'Chinese Mandarin', 'lang_code': 'zh', 'word': '詞典 /词典'},
            {'lang': 'Chinese Mandarin', 'lang_code': 'cmn', 'word': '字典'},
            {'lang': 'Chinese', 'lang_code': 'cmn', 'word': '辭典 /辞典'},
            {'lang': 'Chinese Cantonese', 'lang_code': 'yue', 'word': '詞典 /词典'},
            {'lang': 'Chinese', 'lang_code': 'zh', 'word': '詞典 /词典',
              'tags': ['Hokkien']},
          ],
        },
      ],
    });
    final targets = [
      for (final r in rs)
        if (r.entityType == EntityTypes.translation)
          (r.fields['targetText'], r.fields['targetLanguageCode']),
    ];
    expect(targets, [('词典', 'zh'), ('字典', 'zh'), ('辞典', 'zh')]);
    expect(KaikkiAdapter.mandarinSimplified('中國 /中国'), '中国');
    expect(KaikkiAdapter.mandarinSimplified('中国'), '中国');
  });

  test('zhwiktionary redirect stubs are not senses (trial 1)', () {
    final rs = KaikkiAdapter.fromOptions({
      'sourceName': 'kaikki-zhwiktionary',
      'entryLanguages': ['zh'],
      'definitionLanguageCode': 'zh',
    }).mapEntry({
      'word': '习',
      'pos': 'character',
      'lang_code': 'zh',
      'senses': [
        {'glosses': ['__NOTITLECONVERT__\n關於「习」的發音和釋義，請見「習」。']},
        {'glosses': ['關於「习」的發音和釋義，請見「習」。（此字是「習」的簡化字。）']},
        {'glosses': ['練習']},
      ],
    });
    expect([
      for (final r in rs)
        if (r.entityType == EntityTypes.wordSense) r.fields['definitionText'],
    ], ['練習']);
  });

  test('other languages still drop Han headwords and glosses', () {
    final a = KaikkiAdapter.fromOptions({
      'sourceName': 'kaikki-viwiktionary',
      'entryLanguages': ['vi'],
      'definitionLanguageCode': 'vi',
    });
    expect(
        a.mapEntry({
          'word': '學',
          'pos': 'character',
          'lang_code': 'vi',
          'senses': [
            {'glosses': ['học']},
          ],
        }),
        isEmpty);
  });
}
