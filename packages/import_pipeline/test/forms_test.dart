import 'dart:convert';
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeRepositories;
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

import 'support/tatoeba_support.dart';

/// Forms, form-of links, metadata and unreferenced source records
/// (vocabulary-selection tasks 2.1 to 2.4).
Map<String, Object?> _entry(String word, String pos,
        {List<Map<String, Object?>> senses = const [],
        List<Map<String, Object?>> forms = const []}) =>
    {
      'word': word,
      'pos': pos,
      'lang_code': 'en',
      if (forms.isNotEmpty) 'forms': forms,
      'senses': senses,
    };

Map<String, Object?> _gloss(String g, {List<String> tags = const []}) =>
    {'glosses': [g], if (tags.isNotEmpty) 'tags': tags};

Map<String, Object?> _formOf(String g, String target, List<String> tags) =>
    {
      'glosses': [g],
      'tags': ['form-of', ...tags],
      'form_of': [
        {'word': target}
      ],
    };

final _entries = [
  _entry('run', 'verb', senses: [
    _gloss('to move fast on foot')
  ], forms: [
    {'form': 'runs', 'tags': ['present', 'singular', 'third-person']},
    {'form': 'ran', 'tags': ['past']},
    {'form': 'running', 'tags': ['participle', 'present']},
    {'form': 'en-verb', 'tags': ['inflection-template']},
    {'form': 'run', 'tags': ['canonical']},
  ]),
  _entry('ran', 'verb', senses: [_formOf('simple past of run', 'run', ['past'])]),
  _entry('house', 'noun', senses: [_gloss('a building')]),
  _entry('houses', 'noun',
      senses: [_formOf('plural of house', 'house', ['plural'])]),
  // A dialect past tense: stays a lexeme, adds no form to "bake".
  _entry('book', 'verb', senses: [
    _formOf('simple past of bake', 'bake', ['dialectal', 'past'])
  ]),
  _entry('bake', 'verb', senses: [_gloss('to cook in an oven')]),
  // Target not in the release: stays an ordinary lexeme.
  _entry('wugs', 'noun', senses: [_formOf('plural of wug', 'wug', ['plural'])]),
  // Own sense plus a form-of sense: stays a lexeme and adds a form.
  _entry('colour', 'noun', senses: [
    _gloss('a hue', tags: ['British']),
    {
      'glosses': ['alternative spelling of color'],
      'tags': ['alt-of'],
      'alt_of': [
        {'word': 'color'}
      ],
    },
  ]),
  _entry('color', 'noun', senses: [_gloss('a hue')]),
  _entry('Paris', 'name', senses: [_gloss('the capital of France')]),
  _entry('thou', 'pron', senses: [
    _gloss('you (singular)', tags: ['archaic'])
  ]),
];

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('lkp_forms_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  final adapter = KaikkiAdapter(entryLanguages: {'en'});

  test('adapter: forms, form-of targets, flags and tags', () {
    Map<String, Object?> fields(int i) =>
        adapter.mapEntry(_entries[i]).first.fields;
    expect(fields(0)['forms'], [
      ['ran', 'inflection'],
      ['running', 'inflection'],
      ['runs', 'inflection'],
    ]);
    expect(fields(0).containsKey('formOfOnly'), isFalse);
    expect(fields(1)['formOf'], [
      ['run', 'inflection']
    ]);
    expect(fields(1)['formOfOnly'], isTrue);
    expect(fields(3)['formOf'], [
      ['house', 'plural']
    ]);
    expect(fields(4).containsKey('formOf'), isFalse,
        reason: 'dialectal form-of senses add no form');
    expect(fields(4)['formOfOnly'], isTrue);
    expect(fields(7)['formOf'], [
      ['color', 'alternativeSpelling']
    ]);
    expect(fields(7).containsKey('formOfOnly'), isFalse);
    expect(fields(9)['properNoun'], isTrue);
    expect(fields(10)['senseTags'], [
      ['archaic']
    ]);
    expect(fields(7)['senseTags'], [
      ['British'],
      ['alt-of'],
    ]);
    expect(fields(2).keys.toSet(), {'lemma', 'partOfSpeech', 'senseTags'});
  });

  Future<File> build(String name, {bool streaming = true}) async {
    final dump = File('${tmp.path}/$name.jsonl')
      ..writeAsStringSync(_entries.map(jsonEncode).join('\n'));
    final tatoeba = writeTatoeba(Directory('${tmp.path}/$name-t'), const [
      (1, 'eng', 'She ran home.', 'a'),
      (2, 'vie', 'Cô ấy chạy về nhà.', 'b'),
      (3, 'eng', 'Two houses.', 'a'),
      (4, 'vie', 'Hai ngôi nhà.', 'b'),
    ], const [
      (1, 2),
      (3, 4)
    ]);
    final manifest = SourceLicenseManifest(
        const {kaikkiSourceName: kaikkiLicenseEntry, 'tatoeba': tatoebaLicenseEntry});
    final configs = {
      kaikkiSourceName: SourceConfig(
          sourceName: kaikkiSourceName,
          datasetVersion: 'd1',
          languageCode: LanguageCode('en'),
          importTimestamp: DateTime.utc(2026, 12, 11),
          inputPath: dump.path),
      'tatoeba': configFor('tatoeba', 'en'),
    };
    final publish = PublishConfig(
        outputDirectory: Directory('${tmp.path}/$name-out'),
        version: 'v1',
        publishedAt: DateTime.utc(2026, 12, 11));
    if (streaming) {
      final r = await StreamingImportPipeline(
              licenseManifest: manifest,
              publishConfig: publish,
              mergeLexemes: true)
          .run(adapters: [adapter, tatoeba], configs: configs);
      return r.published.databaseFile;
    }
    PublishResult? published;
    await ImportPipeline(
      licenseManifest: manifest,
      stages: standardStages(
          publish: publishStage(publish, onPublished: (p) => published = p)),
    ).run(adapters: [adapter, tatoeba], configs: configs);
    return published!.databaseFile;
  }

  List<String> formsOf(sqlite.Database db) => [
        for (final r in db.select('SELECT x.lemma, f.form_text, f.kind '
            'FROM lexeme_form f JOIN lexeme x ON x.stable_id = f.lexeme_id '
            'ORDER BY 1, 2'))
          '${r.columnAt(0)}: ${r.columnAt(1)} (${r.columnAt(2)})',
      ];

  for (final streaming in [true, false]) {
    final label = streaming ? 'streaming' : 'in memory';
    test('$label: forms, links through forms, metadata', () async {
      final file = await build(label.replaceAll(' ', '_'), streaming: streaming);
      final db = sqlite.sqlite3.open(file.path, mode: sqlite.OpenMode.readOnly);
      addTearDown(db.dispose);
      expect(formsOf(db), [
        'color: colour (alternativeSpelling)',
        'house: houses (plural)',
        'run: ran (inflection)',
        'run: running (inflection)',
        'run: runs (inflection)',
      ]);
      // "ran" and "houses" link their sentences to the lemma, not to the
      // form-of lexemes.
      expect(linksOf(db), contains('She ran home. -> run/verb #1'));
      expect(linksOf(db), contains('Two houses. -> house/noun #1'));
      expect(linksOf(db).where((l) => l.contains('-> ran/')), isEmpty);
      // The form-of entries stay in the full release (D1).
      expect(
          db.select("SELECT count(*) FROM lexeme WHERE lemma IN "
              "('ran', 'houses', 'wugs', 'book')").first.columnAt(0),
          4);
      // No source record is left without a row pointing at it.
      expect(
          db.select('SELECT count(*) FROM source_record WHERE id NOT IN ('
              'SELECT source_record_id FROM lexeme UNION SELECT '
              'source_record_id FROM word_sense UNION SELECT source_record_id '
              'FROM example_sentence)').first.columnAt(0),
          0);

      final meta = sqlite.sqlite3.open(
          '${file.parent.path}/$releaseMetadataFileName',
          mode: sqlite.OpenMode.readOnly);
      addTearDown(meta.dispose);
      final rows = {
        for (final r in db.select('SELECT stable_id, lemma FROM lexeme'))
          r.columnAt(0) as String: r.columnAt(1) as String,
      };
      final flags = {
        for (final r in meta.select('SELECT * FROM lexeme_meta'))
          rows[r['lexeme_id']]!:
              '${r['form_of_only']}${r['proper_noun']} ${r['tags']}',
      };
      expect(flags['ran'], '10 [["form-of","past"]]');
      expect(flags['houses'], '10 [["form-of","plural"]]');
      expect(flags['Paris'], '01 [[]]');
      expect(flags['thou'], '00 [["archaic"]]');
      expect(flags['house'], '00 [[]]');

      // The repository resolves a form to its lemma (Requirement 4.5).
      final repos = (await KnowledgeRepositories.openReadOnly(file)).valueOrNull!;
      addTearDown(repos.close);
      expect([for (final l in await repos.lexemes.findByForm('ran')) l.lemma],
          ['run']);
    });
  }

  test('streaming and in-memory builds give the same forms', () async {
    final a = sqlite.sqlite3.open((await build('a')).path);
    final b = sqlite.sqlite3.open((await build('b', streaming: false)).path);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    List<String> ids(sqlite.Database db) => [
          for (final r in db.select(
              'SELECT stable_id || lexeme_id || form_text FROM lexeme_form '
              'ORDER BY stable_id'))
            r.columnAt(0) as String,
        ];
    // Lexeme ids differ (the streaming build merges lexemes), so compare
    // texts and kinds.
    expect(formsOf(b), formsOf(a));
    expect(ids(a), isNotEmpty);
  });
}
