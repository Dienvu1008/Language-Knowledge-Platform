import 'dart:convert';
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

/// Vietnamese entries write no `inflection` LexemeForms (Quick Lookup L11,
/// ADR 0019). The entries follow the English edition's data of 2026.12.18:
/// "nhà" lists its classifiers as `forms` tagged `classifier`, "đo đỏ" is a
/// reduplication form-of "đỏ".
Map<String, Object?> _vi(String word, String pos,
        {List<Map<String, Object?>> senses = const [],
        List<Map<String, Object?>> forms = const []}) =>
    {
      'word': word,
      'pos': pos,
      'lang_code': 'vi',
      if (forms.isNotEmpty) 'forms': forms,
      'senses': senses.isEmpty
          ? [
              {'glosses': ['gloss of $word']}
            ]
          : senses,
    };

final _entries = [
  _vi('nhà', 'noun', forms: [
    {'form': '茹', 'tags': ['CJK']},
    {'form': 'cái', 'tags': ['classifier']},
    {'form': 'căn', 'tags': ['classifier']},
    {'form': 'ngôi', 'tags': ['classifier']},
    {'form': 'toà', 'tags': ['classifier']},
    {'form': 'dà', 'tags': ['alternative']},
  ]),
  _vi('đỏ', 'adj'),
  _vi('đo đỏ', 'adj', senses: [
    {
      'glosses': ['reduplication of đỏ'],
      'tags': ['form-of', 'reduplication'],
      'form_of': [
        {'word': 'đỏ'}
      ],
    }
  ]),
  _vi('A', 'letter', forms: [
    {'form': 'a', 'tags': ['lowercase']},
  ]),
  _vi('a', 'letter'),
  _vi('cây', 'noun', forms: [
    {'form': 'cái', 'tags': ['classifier']},
    {'form': 'cơn', 'tags': ['alternative']},
  ]),
  _vi('cái', 'noun', forms: [
    {'form': 'cấy', 'tags': ['alternative']},
  ]),
  // A tag the pipeline does not know: an inflection elsewhere, nothing here.
  _vi('xinh', 'adj', forms: [
    {'form': 'xỉnh', 'tags': ['diminutive']},
  ]),
];

void main() {
  test('formKindFor: classifiers are no forms; Vietnamese keeps spellings',
      () {
    String? k(String lang, List<String> tags) =>
        KaikkiAdapter.formKindFor(lang, tags.toSet());
    // Vietnamese.
    expect(k('vi', ['classifier']), isNull);
    expect(k('vi', ['classifier', 'error-unknown-tag']), isNull);
    expect(k('vi', ['reduplication']), isNull);
    expect(k('vi', ['diminutive', 'reduplication']), isNull);
    expect(k('vi', ['plural']), isNull);
    expect(k('vi', []), isNull);
    expect(k('vi', ['alternative']), 'alternativeSpelling');
    expect(k('vi', ['alternative', 'Internet', 'slang']), 'alternativeSpelling');
    expect(k('vi', ['misspelling']), 'alternativeSpelling');
    expect(k('vi', ['lowercase']), 'alternativeSpelling');
    expect(k('vi', ['uppercase']), 'alternativeSpelling');
    // Other languages: as before, except that a classifier is no form.
    for (final lang in ['en', 'de', 'zh']) {
      expect(k(lang, ['past']), 'inflection', reason: lang);
      expect(k(lang, ['plural']), 'plural', reason: lang);
      expect(k(lang, ['comparative']), 'comparative', reason: lang);
      expect(k(lang, ['superlative']), 'superlative', reason: lang);
      expect(k(lang, ['alternative']), 'alternativeSpelling', reason: lang);
      expect(k(lang, ['lowercase']), 'inflection', reason: lang);
      expect(k(lang, ['reduplication']), 'inflection', reason: lang);
      expect(k(lang, ['classifier']), isNull, reason: lang);
    }
  });

  test('formKindFor: no Vietnamese tag set gives an inflection kind', () {
    // Every subset of the tags seen on Vietnamese forms in 2026.12.18.
    const tags = [
      'classifier', 'reduplication', 'diminutive', 'augmentative',
      'lowercase', 'uppercase', 'alternative', 'misspelling', 'plural',
      'comparative', 'superlative', 'past', 'error-unknown-tag', 'rare', //
    ];
    for (var mask = 0; mask < 1 << tags.length; mask++) {
      final set = {
        for (var i = 0; i < tags.length; i++)
          if (mask & (1 << i) != 0) tags[i],
      };
      final kind = KaikkiAdapter.formKindFor('vi', set);
      expect(kind == null || kind == 'alternativeSpelling', isTrue,
          reason: '$set -> $kind');
    }
  });

  final adapter = KaikkiAdapter(entryLanguages: {'vi'});
  Map<String, Object?> fields(String word) => adapter
      .mapEntry(_entries.firstWhere((e) => e['word'] == word))
      .first
      .fields;

  test('adapter: "nhà" keeps its alternative spelling only', () {
    expect(fields('nhà')['forms'], [
      ['dà', 'alternativeSpelling'],
    ]);
    expect(fields('cây')['forms'], [
      ['cơn', 'alternativeSpelling'],
    ]);
    expect(fields('A')['forms'], [
      ['a', 'alternativeSpelling'],
    ]);
    expect(fields('xinh').containsKey('forms'), isFalse);
  });

  test('adapter: a reduplication is no form of its base', () {
    final f = fields('đo đỏ');
    expect(f.containsKey('formOf'), isFalse);
    // Still an entry of its own, flagged form-of-only for the selection.
    expect(f['formOfOnly'], isTrue);
  });

  test('release: no Vietnamese inflection form, "cái" a form of nothing',
      () async {
    final tmp = Directory.systemTemp.createTempSync('lkp_vi_forms_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final dump = File('${tmp.path}/vi.jsonl')
      ..writeAsStringSync(_entries.map(jsonEncode).join('\n'));
    final r = await StreamingImportPipeline(
      licenseManifest:
          SourceLicenseManifest(const {kaikkiSourceName: kaikkiLicenseEntry}),
      publishConfig: PublishConfig(
          outputDirectory: Directory('${tmp.path}/out'),
          version: 'v1',
          publishedAt: DateTime.utc(2026, 12, 30)),
      mergeLexemes: true,
    ).run(adapters: [
      adapter
    ], configs: {
      kaikkiSourceName: SourceConfig(
          sourceName: kaikkiSourceName,
          datasetVersion: 'd1',
          languageCode: LanguageCode('vi'),
          importTimestamp: DateTime.utc(2026, 12, 30),
          inputPath: dump.path),
    });
    final db = sqlite.sqlite3.open(r.published.databaseFile.path,
        mode: sqlite.OpenMode.readOnly);
    addTearDown(db.close);
    final forms = [
      for (final row in db.select('SELECT x.lemma, f.form_text, f.kind '
          'FROM lexeme_form f JOIN lexeme x ON x.stable_id = f.lexeme_id '
          'ORDER BY 1, 2'))
        '${row.columnAt(0)}: ${row.columnAt(1)} (${row.columnAt(2)})',
    ];
    expect(forms, [
      'A: a (alternativeSpelling)',
      'cái: cấy (alternativeSpelling)',
      'cây: cơn (alternativeSpelling)',
      'nhà: dà (alternativeSpelling)',
    ]);
    expect(
        db.select("SELECT count(*) FROM lexeme_form WHERE kind <> "
            "'alternativeSpelling'").first.columnAt(0),
        0);
  });
}
