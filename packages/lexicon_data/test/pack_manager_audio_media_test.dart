import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:test/test.dart';

/// `PackManager` with audio and media packs (release-readiness R8, closing
/// pm-2-audio Requirement 2.2 and media Requirement 3.2): they are installed,
/// verified, updated and removed like any pack, need their core pack, keep
/// core from being removed, and never orphan saved vocabulary.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final en = LanguageCode('en');
  late Directory tmp;
  late SplitResult split;
  late SplitPack audio1;
  late SplitPack audio2;
  late SplitPack media;
  late PackCatalog catalog1;
  late PackCatalog catalog2;

  Future<SplitPack> writeAudio(String version, int byte) => writeAudioPack(
        directory: Directory('${tmp.path}/audio_$version'),
        language: en,
        version: version,
        sourceRelease: 's1',
        clips: [
          AudioPackClip(
            mediaAssetId: 'commons:En-us-house.ogg',
            lexemeId: Sample.houseLexeme,
            bytes: Uint8List.fromList([byte, byte, byte]),
            licenseId: 'CC-BY-SA-4.0',
            credit: 'Speaker $version, CC BY-SA 4.0, via Wikimedia Commons',
            sourceReference:
                'https://commons.wikimedia.org/wiki/File:En-us-house.ogg',
          ),
        ],
      );

  // The splitter's catalog with the audio and media packs added, as the
  // audio and media builds write it.
  PackCatalog catalogWith(List<SplitPack> extra) {
    final json = jsonDecode(split.catalogFile!.readAsStringSync())
        as Map<String, Object?>;
    json['packs'] = [...json['packs'] as List, for (final p in extra) p.manifest];
    return PackCatalog.parse(jsonEncode(json)).valueOrNull!;
  }

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_pm_media_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    split = await splitRelease(SplitConfig(
      release: release,
      outputDirectory: Directory('${tmp.path}/packs'),
      version: '2026.12.11',
      tierAssignment: tiers,
    ));
    audio1 = await writeAudio('a1', 1);
    audio2 = await writeAudio('a2', 2);
    media = await writeMediaPack(
      directory: Directory('${tmp.path}/media'),
      language: en,
      version: 'm1',
      sourceRelease: 's1',
      artworks: [
        MediaPackArtwork(
          mediaAssetId: 'noto-emoji:1f3e0',
          mediaType: 'image/svg+xml',
          bytes: Uint8List.fromList('<svg/>'.codeUnits),
          licenseId: 'Apache-2.0',
          credit: 'Noto Emoji by Google, Apache License 2.0',
          sourceReference: 'https://github.com/googlefonts/noto-emoji',
        ),
      ],
      links: [
        MediaPackLink(
            lexemeId: Sample.houseLexeme, mediaAssetId: 'noto-emoji:1f3e0'),
      ],
    );
    catalog1 = catalogWith([audio1, media]);
    catalog2 = catalogWith([audio2, media]);
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  late Directory dir;
  late File userFile;
  late PackManager manager;

  setUp(() async {
    dir = Directory(
        '${tmp.path}/installed_${DateTime.now().microsecondsSinceEpoch}')
      ..createSync();
    userFile = File('${dir.path}/user.db');
    final user = (await UserDatabaseMigrator().open(userFile)).valueOrNull!;
    await user.customStatement(
        'INSERT INTO saved_vocabulary_items (id, word_sense_stable_id, '
        'headword_snapshot, definition_snapshot, created_at, '
        'last_modified) VALUES (?, ?, ?, ?, 0, 0)',
        ['item0', Sample.houseSense, 'house', 'a building']);
    await user.close();
    manager = PackManager(
        packDirectory: Directory('${dir.path}/packs'), userDatabase: userFile);
  });

  File splitFile(String id) =>
      split.packs.firstWhere((p) => p.info.packId == id).file;
  Future<Result<InstallReport, LkpError>> installSplit(String id) =>
      manager.install(splitFile(id), catalog1.entry(id)!);
  Future<Result<InstallReport, LkpError>> installAudio(
          SplitPack p, PackCatalog c) =>
      manager.install(p.file, c.entry('en-audio')!);
  Future<Result<InstallReport, LkpError>> installMedia() =>
      manager.install(media.file, catalog1.entry('en-media')!);

  Future<T> withSet<T>(Future<T> Function(KnowledgePackSet set) body) async {
    final set =
        (await KnowledgePackSet.open(manager.installedFiles())).valueOrNull!;
    try {
      return await body(set);
    } finally {
      await set.close();
    }
  }

  test('audio and media need their core pack', () async {
    expect((await installAudio(audio1, catalog1)).errorOrNull!.message,
        contains('needs en-core'));
    expect((await installMedia()).errorOrNull!.message,
        contains('needs en-core'));
    expect(manager.installed(), isEmpty);
  });

  test('installed, opened, updated and removed like any pack', () async {
    await installSplit('en-core');
    final ext = (await installSplit('en-ext')).valueOrNull!;
    expect(ext.resolution.orphaned, 0);

    // Audio and media hold no senses, so the saved item stays as it was.
    final a = (await installAudio(audio1, catalog1)).valueOrNull!;
    final m = (await installMedia()).valueOrNull!;
    expect(a.checksum, catalog1.entry('en-audio')!.sha256);
    expect((a.resolution.orphaned, a.resolution.repointed), (0, 0));
    expect((m.resolution.orphaned, m.resolution.repointed), (0, 0));
    expect(manager.installed().map((p) => p.packId),
        ['en-core', 'en-ext', 'en-audio', 'en-media']);

    final house = StableId(Sample.houseLexeme);
    expect(
        await withSet((s) async => [
              ...(await s.audioClips(house)).single.bytes,
              (await s.illustrations(house)).single.mediaAssetId,
            ]),
        [1, 1, 1, 'noto-emoji:1f3e0']);

    // Update: a newer audio pack replaces the file.
    final update = catalog2.plan(manager.installed());
    expect(update.updates.map((e) => e.packId), ['en-audio']);
    expect((await installAudio(audio2, catalog2)).isSuccess, isTrue);
    expect(
        manager.installed().firstWhere((p) => p.packId == 'en-audio').packVersion,
        'a2');
    expect(
        await withSet(
            (s) async => (await s.audioClips(house)).single.bytes),
        [2, 2, 2]);

    // Core stays while audio and media need it.
    expect((await manager.remove('en-core')).errorOrNull!.message,
        allOf(contains('en-audio'), contains('en-media')));
    expect((await manager.remove('en-audio')).valueOrNull!.orphaned, 0);
    expect((await manager.remove('en-media')).valueOrNull!.orphaned, 0);
    expect(await withSet((s) => s.audioClips(house)), isEmpty);
    expect(manager.installed().map((p) => p.packId), ['en-core', 'en-ext']);
  });

  test('a damaged audio or media pack keeps the installed file', () async {
    await installSplit('en-core');
    await installAudio(audio1, catalog1);
    await installMedia();
    final audioFile = File('${dir.path}/packs/en-audio.sqlite');
    final mediaFile = File('${dir.path}/packs/en-media.sqlite');
    final audioBefore = audioFile.readAsBytesSync();
    final mediaBefore = mediaFile.readAsBytesSync();

    // The newer audio file checked against the older entry.
    expect(
        (await manager.install(audio2.file, catalog1.entry('en-audio')!))
            .errorOrNull!
            .message,
        contains('checksum_mismatch'));
    // A media file listed as the audio pack.
    final asAudio = catalog1.entry('en-audio')!;
    final wrong = CatalogEntry(
      packId: asAudio.packId,
      version: asAudio.version,
      language: asAudio.language,
      tier: asAudio.tier,
      dependsOn: asAudio.dependsOn,
      file: asAudio.file,
      size: asAudio.size,
      sha256: catalog1.entry('en-media')!.sha256,
      counts: asAudio.counts,
      licenses: asAudio.licenses,
    );
    expect((await manager.install(media.file, wrong)).errorOrNull!.message,
        contains('pack_info_mismatch'));
    expect(audioFile.readAsBytesSync(), audioBefore);
    expect(mediaFile.readAsBytesSync(), mediaBefore);
    expect(File('${audioFile.path}.tmp').existsSync(), isFalse);
  });
}
