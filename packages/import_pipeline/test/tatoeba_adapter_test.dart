@Timeout(Duration(minutes: 5))
library;

import 'dart:io';

import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';

import 'support/tatoeba_support.dart';

String _describe(RawRecord r) => '${r.entityType} ${r.sourceRecordKey} '
    '${r.fields} ${r.languageCode?.tag} ${r.licenseId} ${r.attributionText}';

Future<List<String>> _read(TatoebaAdapter a) async =>
    [await for (final r in a.read(configFor('tatoeba', 'en'))) _describe(r)];

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('lkp_tat_adapter_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('emits paired sentences once, then both directions of each pair',
      () async {
    final a = writeTatoeba(
        Directory(tmp.path),
        const [
          (3, 'eng', 'Hello.', 'ann'),
          (1, 'vie', 'Xin chào.', r'\N'),
          (2, 'eng', 'Hi.', 'bob'),
          (4, 'deu', 'Hallo.', 'cy'),
          (5, 'eng', '  ', 'dee'),
          (6, 'vie', 'Chào.', 'eve'),
        ],
        const [(3, 1), (2, 1), (3, 4), (5, 6), (1, 1)],
        cc0: {2});
    final records = [await for (final r in a.read(configFor('tatoeba', 'en'))) r];
    final sentences =
        records.where((r) => r.entityType == EntityTypes.corpusSentence);
    expect([for (final s in sentences) s.sourceRecordKey], ['s/1', 's/2', 's/3']);
    final one = sentences.first;
    expect(one.languageCode, LanguageCode('vi'));
    expect(one.fields, {'text': 'Xin chào.', 'languageCode': 'vi', 'corpusOrder': 1});
    expect(one.licenseId, 'CC-BY-2.0-FR');
    expect(one.attributionText,
        'Tatoeba sentence #1 by Tatoeba contributors '
        '(https://tatoeba.org/sentences/show/1), CC BY 2.0 FR.');
    expect(sentences.elementAt(1).licenseId, 'CC0-1.0');
    expect(
        [
          for (final r in records)
            if (r.entityType == EntityTypes.sentenceTranslation)
              r.sourceRecordKey,
        ],
        ['t/1/2', 't/1/3', 't/2/1', 't/3/1']);
  });

  test('a malformed line names the file and line', () async {
    final f = File('${tmp.path}/links.tsv')..writeAsStringSync('1\t2\nx\t3\n');
    final s = File('${tmp.path}/s.tsv')..writeAsStringSync('');
    final a = TatoebaAdapter(sentenceFiles: [s.path], linkFiles: [f.path]);
    expect(_read(a),
        throwsA(isA<FormatException>().having((e) => e.message, 'message',
            allOf(contains('links.tsv'), contains('line 2')))));
  });

  test('fromOptions reads paths and languages', () {
    final a = TatoebaAdapter.fromOptions({
      'sentences': ['a.tsv'],
      'links': ['b.tsv'],
      'languages': {'eng': 'en'},
    });
    expect(a.sourceName, 'tatoeba');
    expect(a.cc0Files, isEmpty);
    expect(a.languages, {'eng': 'en'});
    expect(() => TatoebaAdapter.fromOptions({'links': ['b.tsv']}),
        throwsFormatException);
  });

  // Feature: pm-1-tatoeba, Property T7: adapter output does not depend on line order
  // **Validates: PM-1 Requirements 1.3, 1.7**
  Glados2(
          any.listWithLengthInRange(0, 15, any.intInRange(0, 30)),
          any.intInRange(1, 10000),
          ExploreConfig(numRuns: 100))
      .test('same records for shuffled files; only paired sentences', (ids, seed) async {
    final rows = <Row>[
      for (var i = 0; i < 30; i++)
        (i + 1, i.isEven ? 'eng' : 'vie', 'Sentence ${i + 1}.', 'u$i'),
    ];
    final links = <(int, int)>[
      for (var k = 0; k + 1 < ids.length; k += 2)
        (ids[k] % 30 + 1, ids[k + 1] % 30 + 1),
    ];
    final plain = await _read(writeTatoeba(Directory('${tmp.path}/a$seed'),
        rows, links, cc0: {1, 2, 3}));
    final shuffled = await _read(writeTatoeba(
        Directory('${tmp.path}/b$seed'), rows, links,
        cc0: {1, 2, 3}, seed: seed));
    expect(shuffled, plain);

    final paired = {
      for (final (a, b) in links)
        if (a != b && (a.isEven != b.isEven)) ...['s/$a', 's/$b'],
    };
    final emitted = {
      for (final line in plain)
        if (line.startsWith(EntityTypes.corpusSentence)) line.split(' ')[1],
    };
    expect(emitted, paired);
  });
}
