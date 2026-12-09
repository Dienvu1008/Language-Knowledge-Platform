import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

const _license = SourceLicenseEntry(licenseId: 'CC0-1.0', attributionText: 't');
final _manifest = SourceLicenseManifest(const {'a': _license, 'b': _license});

final class _Stub implements ImportAdapter {
  _Stub(this.sourceName, this.records);
  @override
  final String sourceName;
  final List<RawRecord> records;
  @override
  Stream<RawRecord> read(SourceConfig config) => Stream.fromIterable(records);
}

RawRecord _lexeme(String key, String lemma, {String pos = 'noun'}) => RawRecord(
    entityType: EntityTypes.lexeme,
    sourceRecordKey: key,
    fields: {'lemma': lemma, 'partOfSpeech': pos});

RawRecord _sense(String lexemeKey, int order, String text) => RawRecord(
    entityType: EntityTypes.wordSense,
    sourceRecordKey: '$lexemeKey#s$order',
    fields: {
      'lexemeKey': lexemeKey,
      'definitionText': text,
      'definitionLanguageCode': 'en',
      'senseOrder': order,
    });

RawRecord _ipa(String lexemeKey, int i, String ipa, String? region) => RawRecord(
    entityType: EntityTypes.pronunciation,
    sourceRecordKey: '$lexemeKey#p$i',
    fields: {'lexemeKey': lexemeKey, 'ipa': ipa, if (region != null) 'region': region});

RawRecord _lexTranslation(String lexemeKey, int i, String text) => RawRecord(
    entityType: EntityTypes.translation,
    sourceRecordKey: '$lexemeKey#t$i',
    fields: {
      'lexemeKey': lexemeKey,
      'targetText': text,
      'targetLanguageCode': 'vi',
    });

/// Source a: two etymologies of "house" (noun) and "house" (verb).
/// Source b: "house" (noun) with Vietnamese glosses and "House" (noun).
final _a = [
  _lexeme('en/house/noun/1', 'house'),
  _sense('en/house/noun/1', 0, 'a building'),
  _sense('en/house/noun/1', 1, 'a family'),
  _ipa('en/house/noun/1', 0, '/haʊs/', 'UK'),
  _lexTranslation('en/house/noun/1', 0, 'nhà'),
  _lexeme('en/house/noun/2', 'house'),
  _sense('en/house/noun/2', 0, 'a theatre audience'),
  _lexeme('en/house/verb', 'house', pos: 'verb'),
  _sense('en/house/verb', 0, 'to shelter'),
];
final _b = [
  _lexeme('en/house/noun', 'house'),
  _sense('en/house/noun', 0, 'ngôi nhà'),
  _ipa('en/house/noun', 0, '/haʊs/', 'UK'),
  _ipa('en/house/noun', 1, '/haʊs/', 'US'),
  _lexTranslation('en/house/noun', 0, 'nhà'),
  _lexTranslation('en/house/noun', 1, 'căn nhà'),
  _lexeme('en/House/noun', 'House'),
  _sense('en/House/noun', 0, 'a legislative chamber'),
];

SourceConfig _config(String name) => SourceConfig(
      sourceName: name,
      datasetVersion: 'd1',
      languageCode: LanguageCode('en'),
      importTimestamp: DateTime.utc(2026, 1, 1),
    );

Future<StreamingRunResult> _run(String dir,
        {bool merge = true, int batchSize = 20000}) =>
    StreamingImportPipeline(
      licenseManifest: _manifest,
      publishConfig: PublishConfig(
        outputDirectory: Directory(dir),
        version: 'v1',
        publishedAt: DateTime.utc(2026, 1, 2),
      ),
      batchSize: batchSize,
      mergeLexemes: merge,
    ).run(
      adapters: [_Stub('a', _a), _Stub('b', _b)],
      configs: {'a': _config('a'), 'b': _config('b')},
    );

void main() {
  late Directory tmp;
  late Database db;
  late StreamingRunResult result;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_merge_');
    result = await _run('${tmp.path}/m');
    db = sqlite3.open(result.published.databaseFile.path,
        mode: OpenMode.readOnly);
  });
  tearDownAll(() {
    db.dispose();
    tmp.deleteSync(recursive: true);
  });

  final houseNoun = mergedLexemeId('en', 'noun', 'house').value;

  test('lexemes with the same language, lemma and part of speech merge', () {
    final rows = db.select(
        'SELECT stable_id, lemma, part_of_speech FROM lexeme ORDER BY lemma, '
        'part_of_speech');
    expect([for (final r in rows) '${r['lemma']}/${r['part_of_speech']}'],
        ['House/noun', 'house/noun', 'house/verb']);
    expect(rows.any((r) => r['stable_id'] == houseNoun), isTrue);
    expect(result.published.manifest['counts'], containsPair('lexeme', 3));
  });

  test('merged senses keep their identity and are renumbered by source order',
      () {
    final senses = db.select(
        'SELECT w.definition_text, w.sense_order, s.source_name FROM word_sense '
        'w JOIN source_record s ON s.id = w.source_record_id '
        'WHERE w.lexeme_id = ? ORDER BY w.sense_order', [houseNoun]);
    expect([for (final r in senses) r['sense_order']], [0, 1, 2, 3]);
    expect([for (final r in senses) r['source_name']], ['a', 'a', 'a', 'b']);
    expect(senses.last['definition_text'], 'ngôi nhà');
    // Each source's own order survives inside its etymology.
    final a = [for (final r in senses.take(3)) r['definition_text']];
    expect(a.indexOf('a building'), lessThan(a.indexOf('a family')));
    // Sense Stable_Identifiers are the per-source ones, so saved vocabulary
    // keeps pointing at the same senses.
    expect(
        db.select('SELECT 1 FROM word_sense WHERE stable_id = ?',
            [stableIdFor('b', EntityTypes.wordSense, 'en/house/noun#s0').value]),
        hasLength(1));
  });

  test('the merged lexeme takes the first source\'s source record', () {
    final row = db.select(
        'SELECT s.source_name FROM lexeme l JOIN source_record s '
        'ON s.id = l.source_record_id WHERE l.stable_id = ?', [houseNoun]);
    expect(row.single['source_name'], 'a');
  });

  test('duplicate pronunciations and lexeme-level translations are kept once',
      () {
    final ipa = db.select(
        "SELECT ipa, coalesce(region, '') AS region FROM pronunciation "
        'WHERE lexeme_id = ? ORDER BY region', [houseNoun]);
    expect([for (final r in ipa) r['region']], ['UK', 'US']);
    final t = db.select(
        'SELECT target_text FROM translation WHERE lexeme_id = ? '
        'ORDER BY target_text', [houseNoun]);
    expect([for (final r in t) r['target_text']], ['căn nhà', 'nhà']);
  });

  test('every reference points at an existing record', () {
    expect(db.select('PRAGMA foreign_key_check'), isEmpty);
    expect(
        db.select('SELECT count(*) AS c FROM lexeme_fts').single['c'], 3);
  });

  test('the merged release does not depend on batch size', () async {
    final small = await _run('${tmp.path}/s', batchSize: 1);
    expect(small.published.databaseFile.readAsBytesSync(),
        result.published.databaseFile.readAsBytesSync());
  });

  test('without merging every source lexeme stays separate', () async {
    final plain = await _run('${tmp.path}/p', merge: false);
    expect(plain.published.manifest['counts'], containsPair('lexeme', 5));
  });
}