import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:test/test.dart';

/// Pack set, catalog and manager unit tests (language-packs tasks 3.1, 5.1,
/// 5.3) on the sample release split into en-core, en-ext and vi-full.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late File release;
  late SplitResult split;
  late PackCatalog catalog;

  File pack(String id) =>
      split.packs.firstWhere((p) => p.info.packId == id).file;
  CatalogEntry entry(String id) => catalog.entry(id)!;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_packs_');
    release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    split = await splitRelease(SplitConfig(
      release: release,
      outputDirectory: Directory('${tmp.path}/packs'),
      version: '2026.12.11',
      tierAssignment: tiers,
    ));
    catalog = PackCatalog.parse(split.catalogFile!.readAsStringSync())
        .valueOrNull!;
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  group('KnowledgePackSet.open', () {
    Future<String> error(List<File> files) async =>
        (await KnowledgePackSet.open(files)).errorOrNull!.message;

    test('opens the full set in pack order', () async {
      final set = (await KnowledgePackSet.open(
              [pack('vi-full'), pack('en-ext'), pack('en-core')]))
          .valueOrNull!;
      addTearDown(set.close);
      expect(set.packs.map((p) => p.packId), ['en-core', 'en-ext', 'vi-full']);
      expect(set.languages, {LanguageCode('en'), LanguageCode('vi')});
      // A lookup by lemma spans packs; examples come from the lexeme's pack.
      expect((await set.lexemes.findByLemma('house')).single.id.value,
          Sample.houseLexeme);
      final ex = await set.examples.getByLexeme(StableId(Sample.lookLexeme));
      expect(ex.single.text, 'I look at the house.');
      // The translation target lives in vi-full.
      expect(
          (await set.examples.getTranslations(StableId(Sample.enSentence)))
              .single
              .lexemeId!
              .value,
          Sample.nhaLexeme);
    });

    test('a missing target pack hides the sentence translation', () async {
      final set =
          (await KnowledgePackSet.open([pack('en-core')])).valueOrNull!;
      addTearDown(set.close);
      expect(
          await set.examples.getTranslations(StableId(Sample.enSentence)),
          isEmpty);
      expect(await set.lexemes.getById(StableId(Sample.houseLexeme)), isNull);
    });

    test('a missing dependency fails', () async {
      expect(await error([pack('en-ext')]),
          contains('needs pack en-core'));
    });

    test('a duplicate pack fails', () async {
      final copy = pack('vi-full').copySync('${tmp.path}/dup.sqlite');
      expect(await error([pack('vi-full'), copy]), contains('Duplicate'));
    });

    test('a legacy file with other packs fails, alone it is legacy',
        () async {
      expect(await error([release, pack('vi-full')]),
          contains('without pack_info'));
      final set = (await KnowledgePackSet.open([release])).valueOrNull!;
      addTearDown(set.close);
      expect(set.packs.single.isLegacy, isTrue);
      expect(set.languages, {LanguageCode('en'), LanguageCode('vi')});
    });

    test('a missing file fails without its path', () async {
      final msg = await error([File('${tmp.path}/none.sqlite')]);
      expect(msg, contains('none.sqlite'));
      expect(msg, isNot(contains(tmp.path)));
    });
  });

  group('PackCatalog', () {
    test('parses the splitter output', () {
      expect(catalog.sourceRelease, 's1');
      expect(catalog.packs.map((p) => p.packId),
          ['en-core', 'en-ext', 'vi-full']);
      expect(entry('en-ext').dependsOn, ['en-core']);
      expect(entry('vi-full').licenses, ['CC-BY-2.0-FR', 'CC-BY-SA-4.0']);
      expect(entry('en-core').counts['lexeme'], 1);
    });

    test('malformed input is a ValidationError', () {
      final good = split.catalogFile!.readAsStringSync();
      for (final bad in [
        'not json',
        '[]',
        '{"catalogVersion": 2, "sourceRelease": "s", "packs": []}',
        good.replaceFirst('"sha256": "', '"sha256": "x'),
        good.replaceFirst('"tier": "core"', '"tier": "big"'),
        good.replaceFirst(
            '"file": "knowledge_en-core', '"file": "../knowledge_en-core'),
        good.replaceFirst('"dependsOn": [\n        "en-core"\n      ]',
            '"dependsOn": ["xx-core"]'),
      ]) {
        expect(PackCatalog.parse(bad).errorOrNull, isA<ValidationError>(),
            reason: bad.length > 60 ? bad.substring(0, 60) : bad);
      }
    });

    test('plan reports missing, newer and missing dependencies', () {
      PackInfo info(String id, String v, {List<String> deps = const []}) {
        final parts = id.split('-');
        return PackInfo(
            packId: id,
            packVersion: v,
            language: LanguageCode(parts[0]),
            tier: PackTier.tryParse(parts[1])!,
            dependsOn: deps,
            sourceRelease: v,
            formatVersion: 3);
      }

      final plan = catalog.plan([
        info('en-ext', '2026.12.11', deps: ['en-core']),
        info('vi-full', '2026.12.01'),
      ]);
      expect(plan.notInstalled.map((e) => e.packId), ['en-core']);
      expect(plan.updates.map((e) => e.packId), ['vi-full']);
      expect(plan.missingDependencies, ['en-core']);
    });
  });

  group('PackManager', () {
    late Directory dir;
    late File userFile;
    late PackManager manager;

    setUp(() async {
      dir = Directory('${tmp.path}/installed_${DateTime.now().microsecondsSinceEpoch}')
        ..createSync();
      userFile = File('${dir.path}/user.db');
      final user = (await UserDatabaseMigrator().open(userFile)).valueOrNull!;
      for (final (i, sense) in [Sample.houseSense, Sample.nhaSense].indexed) {
        await user.customStatement(
            'INSERT INTO saved_vocabulary_items (id, word_sense_stable_id, '
            'headword_snapshot, definition_snapshot, created_at, '
            'last_modified) VALUES (?, ?, ?, ?, 0, 0)',
            ['item$i', sense, 'head$i', 'def$i']);
      }
      await user.close();
      manager = PackManager(
          packDirectory: Directory('${dir.path}/packs'),
          userDatabase: userFile);
    });

    Future<Map<String, bool>> orphaned() async {
      final user = (await UserDatabaseMigrator().open(userFile)).valueOrNull!;
      try {
        return {
          for (final r in await user
              .customSelect('SELECT word_sense_stable_id, is_orphaned FROM '
                  'saved_vocabulary_items ORDER BY id')
              .get())
            r.read<String>('word_sense_stable_id'): r.read<int>('is_orphaned') != 0,
        };
      } finally {
        await user.close();
      }
    }

    Future<Result<InstallReport, LkpError>> install(String id) =>
        manager.install(pack(id), entry(id));

    test('installs in dependency order, orphans and un-orphans saved items',
        () async {
      expect((await install('en-ext')).errorOrNull!.message,
          contains('needs en-core'));
      expect(manager.installed(), isEmpty);

      expect((await install('en-core')).valueOrNull!.resolution.orphaned, 2);
      final ext = (await install('en-ext')).valueOrNull!;
      expect(ext.resolution.unchanged, 1);
      expect(await orphaned(),
          {Sample.houseSense: false, Sample.nhaSense: true});
      await install('vi-full');
      expect(manager.installed().map((p) => p.packId),
          ['en-core', 'en-ext', 'vi-full']);
      expect(manager.installedFiles().map((f) => f.uri.pathSegments.last),
          ['en-core.sqlite', 'en-ext.sqlite', 'vi-full.sqlite']);
      expect(await orphaned(),
          {Sample.houseSense: false, Sample.nhaSense: false});

      // Removing core is refused while ext needs it.
      expect((await manager.remove('en-core')).errorOrNull!.message,
          contains('needed by en-ext'));
      final removed = (await manager.remove('en-ext')).valueOrNull!;
      expect(removed.orphaned, 1);
      expect(await orphaned(),
          {Sample.houseSense: true, Sample.nhaSense: false});
      expect((await manager.remove('en-ext')).errorOrNull,
          isA<ValidationError>());

      // Installing it again un-orphans the item (Requirement 5.5).
      await install('en-ext');
      expect(await orphaned(),
          {Sample.houseSense: false, Sample.nhaSense: false});
    });

    test('a checksum or pack_info mismatch keeps the installed file',
        () async {
      await install('vi-full');
      final installed = File('${dir.path}/packs/vi-full.sqlite');
      final before = installed.readAsBytesSync();
      final e = entry('vi-full');
      CatalogEntry withSha(String sha, {String? packId}) => CatalogEntry(
            packId: packId ?? e.packId,
            version: e.version,
            language: e.language,
            tier: e.tier,
            dependsOn: e.dependsOn,
            file: e.file,
            size: e.size,
            sha256: sha,
            counts: e.counts,
            licenses: e.licenses,
          );
      expect(
          (await manager.install(pack('vi-full'), withSha('0' * 64)))
              .errorOrNull!
              .message,
          contains('checksum_mismatch'));
      // Right checksum, wrong pack.
      expect(
          (await manager.install(
                  pack('vi-full'), withSha(e.sha256, packId: 'en-core')))
              .errorOrNull!
              .message,
          contains('pack_info_mismatch'));
      expect(installed.readAsBytesSync(), before);
      expect(manager.installed().map((p) => p.packId), ['vi-full']);
      expect(File('${installed.path}.tmp').existsSync(), isFalse);
    });

    test('without a User_Database nothing is resolved', () async {
      final m = PackManager(packDirectory: Directory('${dir.path}/other'));
      final r = (await m.install(pack('vi-full'), entry('vi-full')))
          .valueOrNull!;
      expect(r.resolution.orphaned, 0);
      expect((await m.remove('vi-full')).valueOrNull!.orphaned, 0);
      expect(m.installed(), isEmpty);
    });
  });
}
