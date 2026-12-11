import 'dart:convert';
import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_data/lexicon_data.dart' show PackTier;
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

import 'support/tatoeba_support.dart';

/// Splitter unit tests on a fixture release (language-packs task 2.3).
void main() {
  late Directory tmp;
  late File release;

  const sentences = <Row>[
    (1, 'eng', 'I look up the word.', 'alice'),
    (2, 'vie', 'Tôi tra từ đó.', 'binh'),
    (3, 'eng', 'The house is big.', 'carol'),
    (4, 'vie', 'Nhà to.', 'binh'),
    (7, 'eng', 'My bicycle is red.', 'dave'),
    (8, 'vie', 'Xe đạp của tôi màu đỏ.', 'binh'),
  ];
  const links = [(1, 2), (3, 4), (7, 8)];

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_split_');
    final adapter = writeTatoeba(Directory('${tmp.path}/t'), sentences, links);
    release = (await runStreaming('${tmp.path}/release', adapter))
        .published
        .databaseFile;
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  sqlite.Database open(File f) =>
      sqlite.sqlite3.open(f.path, mode: sqlite.OpenMode.readOnly);
  List<String> col(sqlite.Database db, String sql) =>
      [for (final r in db.select(sql)) '${r.columnAt(0)}'];
  String lexemeId(String lang, String lemma, String pos) {
    final db = open(release);
    try {
      return db.select(
          'SELECT stable_id FROM lexeme WHERE language_code = ? AND '
          'lemma = ? AND part_of_speech = ?',
          [lang, lemma, pos]).single.columnAt(0) as String;
    } finally {
      db.dispose();
    }
  }

  Future<SplitResult> split(String name, {String? tiers}) {
    File? tierFile;
    if (tiers != null) {
      tierFile = File('${tmp.path}/$name.tsv')..writeAsStringSync(tiers);
    }
    return splitRelease(SplitConfig(
      release: release,
      outputDirectory: Directory('${tmp.path}/$name'),
      version: '2026.12.11',
      tierAssignment: tierFile,
    ));
  }

  void expectLossless(SplitResult r) {
    final diff = compareSplit(release, [for (final p in r.packs) p.file]);
    for (final e in diff.entries) {
      expect(e.value, (missing: 0, extra: 0), reason: e.key);
    }
  }

  test('without a Tier_Assignment: one full pack per language', () async {
    final r = await split('full');
    expect(r.ok, isTrue);
    expect([for (final p in r.packs) p.info.packId], ['en-full', 'vi-full']);
    expectLossless(r);

    final catalog = jsonDecode(r.catalogFile!.readAsStringSync()) as Map;
    expect(catalog['catalogVersion'], 1);
    expect(catalog['sourceRelease'], 'v1');
    final en = (catalog['packs'] as List).first as Map;
    expect(en['packId'], 'en-full');
    expect(en['file'], 'knowledge_en-full_2026.12.11.sqlite');
    expect(en['dependsOn'], isEmpty);
    expect(en['size'], r.packs.first.file.lengthSync());
    expect(en['licenses'], ['CC-BY-2.0-FR', 'CC-BY-SA-4.0']);
    expect(File('${tmp.path}/full/en-full_manifest.json').existsSync(), isTrue);

    final db = open(r.packs.first.file);
    addTearDown(db.dispose);
    expect(col(db, 'SELECT DISTINCT language_code FROM lexeme'), ['en']);
    expect(col(db, 'SELECT tier || depends_on FROM pack_info'), ['full[]']);
    // FTS rebuilt from the pack's own rows.
    expect(col(db, "SELECT count(*) FROM lexeme_fts WHERE lexeme_fts MATCH 'house'"),
        ['1']);
    expect(col(db, "SELECT count(*) FROM lexeme_fts WHERE lexeme_fts MATCH 'xe'"),
        ['0']);
    // Soft_Reference: the English sentence keeps its Vietnamese translation
    // row, whose target sentence lives in vi-full.
    final soft = col(
        db,
        'SELECT t.translation_example_id FROM example_translation t '
        'WHERE NOT EXISTS (SELECT 1 FROM example_sentence e '
        'WHERE e.stable_id = t.translation_example_id)');
    expect(soft, hasLength(3));
    final vi = open(r.packs.last.file);
    addTearDown(vi.dispose);
    for (final id in soft) {
      expect(col(vi, "SELECT count(*) FROM example_sentence WHERE "
          "stable_id = '$id'"), ['1']);
    }
  });

  test('core and ext: ext depends on core, a shared sentence is copied',
      () async {
    // "I look up the word." links I/pronoun (core) and look up/verb (ext).
    final r = await split('tiers',
        tiers: '${lexemeId('en', 'I', 'pronoun')}\tcore\n'
            '${lexemeId('en', 'house', 'noun')}\tcore\n');
    expect(r.ok, isTrue);
    expect([for (final p in r.packs) p.info.packId],
        ['en-core', 'en-ext', 'vi-full']);
    expect(r.packs[1].info.dependsOn, ['en-core']);
    expect(r.packs[1].info.tier, PackTier.ext);
    expectLossless(r);

    String sentenceRow(File f) {
      final db = open(f);
      try {
        return col(
                db,
                "SELECT stable_id || '|' || sentence_text || '|' || "
                "source_record_id FROM example_sentence "
                "WHERE sentence_text = 'I look up the word.'")
            .single;
      } finally {
        db.dispose();
      }
    }

    expect(sentenceRow(r.packs[0].file), sentenceRow(r.packs[1].file));
    final core = open(r.packs[0].file);
    addTearDown(core.dispose);
    expect(col(core, 'SELECT lemma FROM lexeme ORDER BY lemma'),
        ['I', 'house']);
  });

  test('an empty tier writes no pack', () async {
    final db = open(release);
    final all = col(db, "SELECT stable_id FROM lexeme WHERE language_code = 'en'");
    db.dispose();
    final r = await split('empty', tiers: all.map((id) => '$id\tcore').join('\n'));
    expect([for (final p in r.packs) p.info.packId], ['en-core', 'vi-full']);
    expect(File('${tmp.path}/empty/knowledge_en-ext_2026.12.11.sqlite')
        .existsSync(), isFalse);
    expectLossless(r);
  });

  test('a malformed Tier_Assignment is a FormatException', () async {
    await expectLater(split('bad', tiers: 'x\tfull\n'),
        throwsA(isA<FormatException>()));
  });

  test('splitting twice gives identical files', () async {
    final a = await split('det_a');
    final b = await split('det_b');
    for (var i = 0; i < a.packs.length; i++) {
      expect(b.packs[i].file.readAsBytesSync(), a.packs[i].file.readAsBytesSync());
    }
    expect(b.catalogFile!.readAsStringSync(), a.catalogFile!.readAsStringSync());
  });

  test('a dangling Hard_Reference exits 65 without a catalog', () async {
    final broken = File('${tmp.path}/broken.sqlite');
    release.copySync(broken.path);
    final db = sqlite.sqlite3.open(broken.path);
    db.execute("DELETE FROM source_record WHERE id = (SELECT source_record_id "
        "FROM lexeme WHERE lemma = 'house')");
    db.dispose();
    final err = StringBuffer();
    final code = await runSplitCli([
      '--release', broken.path, '--out', '${tmp.path}/broken_out',
      '--version', 'x',
    ], out: StringBuffer(), err: err);
    expect(code, 65);
    expect(err.toString(), contains('lexeme.source_record_id -> source_record'));
    expect(File('${tmp.path}/broken_out/catalog.json').existsSync(), isFalse);
  });

  test('a source record no row points at is in no pack and is reported',
      () async {
    final extra = File('${tmp.path}/orphan_source.sqlite');
    release.copySync(extra.path);
    final db = sqlite.sqlite3.open(extra.path);
    db.execute("INSERT INTO source_record VALUES ('zz_orphan', 'merged', "
        "'CC0-1.0', 'a', 'en', 0, 'd1', 'unverified', 'imported', '[]')");
    db.dispose();
    final r = await splitRelease(SplitConfig(
      release: extra,
      outputDirectory: Directory('${tmp.path}/orphan_out'),
      version: 'x',
    ));
    final files = [for (final p in r.packs) p.file];
    expect(compareSplit(extra, files)['source_record'],
        (missing: 1, extra: 0));
    expect(
        compareSplit(extra, files, referencedSourceRecordsOnly: true)
            .values
            .every((d) => d == (missing: 0, extra: 0)),
        isTrue);
    expect(unreferencedSourceRecords(extra), {'merged': 1});
  });

  test('usage errors exit 64', () async {
    expect(await runSplitCli(['--release', 'x'], err: StringBuffer()), 64);
    expect(
        await runSplitCli(
            ['--release', 'x', '--out', 'y', '--version', 'v',
              '--default-tier', 'full'],
            err: StringBuffer()),
        64);
  });
}
