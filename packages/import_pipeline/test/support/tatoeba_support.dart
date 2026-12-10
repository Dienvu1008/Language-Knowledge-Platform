import 'dart:io';
import 'dart:math';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Test helpers for PM-1: a stub dictionary source and Tatoeba files.

const dictLicense =
    SourceLicenseEntry(licenseId: 'CC-BY-SA-4.0', attributionText: 'Dict.');

final manifest = SourceLicenseManifest(
    const {'dict': dictLicense, 'tatoeba': tatoebaLicenseEntry});

final class StubAdapter implements ImportAdapter {
  StubAdapter(this.sourceName, this.records);
  @override
  final String sourceName;
  final List<RawRecord> records;
  @override
  Stream<RawRecord> read(SourceConfig config) => Stream.fromIterable(records);
}

/// A lexeme of [lang] with [lemma] and [pos].
RawRecord lexeme(String lang, String lemma, {String pos = 'noun'}) => RawRecord(
      entityType: EntityTypes.lexeme,
      sourceRecordKey: '$lang/$lemma/$pos',
      languageCode: LanguageCode(lang),
      fields: {'lemma': lemma, 'partOfSpeech': pos},
    );

/// Dictionary source used by the PM-1 tests.
List<RawRecord> dictionary() => [
      lexeme('en', 'look'),
      lexeme('en', 'look', pos: 'verb'),
      lexeme('en', 'up', pos: 'adverb'),
      lexeme('en', 'look up', pos: 'verb'),
      lexeme('en', 'house'),
      lexeme('en', 'bicycle'),
      lexeme('en', 'I', pos: 'pronoun'),
      lexeme('en', 'US', pos: 'noun'),
      lexeme('vi', 'xe'),
      lexeme('vi', 'đạp', pos: 'verb'),
      lexeme('vi', 'xe đạp'),
      lexeme('vi', 'tôi', pos: 'pronoun'),
      lexeme('vi', 'nhà'),
    ];

SourceConfig configFor(String name, String lang) => SourceConfig(
      sourceName: name,
      datasetVersion: 'd1',
      languageCode: LanguageCode(lang),
      importTimestamp: DateTime.utc(2026, 12, 5),
    );

/// One Tatoeba sentence row.
typedef Row = (int id, String lang, String text, String user);

/// Writes Tatoeba files into [dir] (lines optionally shuffled with [seed])
/// and returns an adapter over them.
TatoebaAdapter writeTatoeba(Directory dir, List<Row> sentences,
    List<(int, int)> links,
    {Set<int> cc0 = const {}, int? seed}) {
  dir.createSync(recursive: true);
  List<String> order(List<String> lines) =>
      seed == null ? lines : (List.of(lines)..shuffle(Random(seed)));
  final s = File('${dir.path}/sentences.tsv')
    ..writeAsStringSync(order([
      for (final r in sentences)
        '${r.$1}\t${r.$2}\t${r.$3}\t${r.$4}\t2020-01-01\t2020-01-01',
    ]).join('\n'));
  final l = File('${dir.path}/links.tsv')
    ..writeAsStringSync(
        order([for (final p in links) '${p.$1}\t${p.$2}']).join('\n'));
  final c = File('${dir.path}/cc0.tsv')
    ..writeAsStringSync(order([
      for (final r in sentences)
        if (cc0.contains(r.$1)) '${r.$1}\t${r.$2}\t${r.$3}\t2020-01-01',
    ]).join('\n'));
  return TatoebaAdapter(
      sentenceFiles: [s.path], linkFiles: [l.path], cc0Files: [c.path]);
}

/// Runs the streaming pipeline over the dictionary and [tatoeba].
Future<StreamingRunResult> runStreaming(String out, TatoebaAdapter tatoeba,
        {int batchSize = 20000, int sentenceCap = 5, bool merge = true,
        List<RawRecord>? dict}) =>
    StreamingImportPipeline(
      licenseManifest: manifest,
      publishConfig: PublishConfig(
        outputDirectory: Directory(out),
        version: 'v1',
        publishedAt: DateTime.utc(2026, 12, 6),
        sentenceCap: sentenceCap,
      ),
      batchSize: batchSize,
      mergeLexemes: merge,
    ).run(
      adapters: [StubAdapter('dict', dict ?? dictionary()), tatoeba],
      configs: {
        'dict': configFor('dict', 'en'),
        'tatoeba': configFor('tatoeba', 'en'),
      },
    );

/// Runs the in-memory pipeline over the same inputs.
Future<PublishResult> runInMemory(String out, TatoebaAdapter tatoeba,
    {int sentenceCap = 5}) async {
  PublishResult? published;
  await ImportPipeline(
    licenseManifest: manifest,
    stages: standardStages(
      publish: publishStage(
        PublishConfig(
          outputDirectory: Directory(out),
          version: 'v1',
          publishedAt: DateTime.utc(2026, 12, 6),
          sentenceCap: sentenceCap,
        ),
        onPublished: (p) => published = p,
      ),
    ),
  ).run(
    adapters: [StubAdapter('dict', dictionary()), tatoeba],
    configs: {
      'dict': configFor('dict', 'en'),
      'tatoeba': configFor('tatoeba', 'en'),
    },
  );
  return published!;
}

sqlite.Database openRelease(PublishResult p) =>
    sqlite.sqlite3.open(p.databaseFile.path, mode: sqlite.OpenMode.readOnly);

/// `(sentence text, lexeme lemma/pos, rank)` for every link, sorted.
List<String> linksOf(sqlite.Database db) => [
      for (final r in db.select(
          'SELECT e.sentence_text, x.lemma, x.part_of_speech, l.rank '
          'FROM example_link l JOIN example_sentence e ON e.stable_id = '
          'l.example_id JOIN lexeme x ON x.stable_id = l.lexeme_id '
          // Generated corpora may repeat a sentence text; the rank and the
          // identifiers make the order total.
          'ORDER BY 1, 2, 3, 4, l.example_id, l.lexeme_id'))
        '${r.columnAt(0)} -> ${r.columnAt(1)}/${r.columnAt(2)} #${r.columnAt(3)}',
    ];

/// `(sentence, translation)` text pairs, sorted.
List<String> translationsOf(sqlite.Database db) => [
      for (final r in db.select(
          'SELECT a.sentence_text, b.sentence_text FROM example_translation t '
          'JOIN example_sentence a ON a.stable_id = t.example_id '
          'JOIN example_sentence b ON b.stable_id = t.translation_example_id '
          'ORDER BY 1, 2'))
        '${r.columnAt(0)} => ${r.columnAt(1)}',
    ];
