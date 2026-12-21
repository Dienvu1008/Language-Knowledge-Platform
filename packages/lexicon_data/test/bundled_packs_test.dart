@Timeout(Duration(minutes: 10))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';

/// Packs shipped with an app, opened in place (release-readiness task 3,
/// R5).
void main() {
  late Directory tmp;
  late Directory bundle;
  late List<String> packIds;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_bundled_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    bundle = Directory('${tmp.path}/bundle');
    final split = await splitRelease(SplitConfig(
        release: release,
        outputDirectory: bundle,
        version: 'p1',
        tierAssignment: tiers));
    final audio = await writeAudioPack(
        directory: bundle,
        language: LanguageCode('en'),
        version: 'p1',
        sourceRelease: 's1',
        clips: [
          AudioPackClip(
              mediaAssetId: 'm1',
              lexemeId: Sample.houseLexeme,
              bytes: Uint8List.fromList([1, 2]),
              licenseId: 'CC0-1.0',
              credit: 'Speaker',
              sourceReference: 'https://commons.wikimedia.org/'),
        ]);
    final catalogFile = File('${bundle.path}/catalog.json');
    final catalog =
        jsonDecode(catalogFile.readAsStringSync()) as Map<String, Object?>;
    catalog['packs'] = [...catalog['packs']! as List, audio.manifest];
    catalogFile.writeAsStringSync(jsonEncode(catalog));
    packIds = [
      for (final p in split.packs) p.info.packId,
      audio.info.packId,
    ];
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  /// A copy of the bundle, so each run can damage files.
  Directory copyBundle(String name) {
    final dir = Directory('${tmp.path}/$name')..createSync(recursive: true);
    for (final f in bundle.listSync().whereType<File>()) {
      f.copySync('${dir.path}/${f.uri.pathSegments.last}');
    }
    return dir;
  }

  Map<String, Map<String, Object?>> entries(Directory dir) => {
        for (final e in (jsonDecode(File('${dir.path}/catalog.json')
                .readAsStringSync()) as Map)['packs'] as List)
          (e as Map)['packId'] as String: e.cast<String, Object?>(),
      };

  test('a good bundle: every pack usable, verified once per app version',
      () async {
    final dir = copyBundle('good');
    final state = File('${tmp.path}/good-state.json');
    final first = await checkBundledPacks(
        directory: dir, appVersion: '1.0.0', stateFile: state);
    expect(first.problems, isEmpty);
    expect(first.usable.length, packIds.length);
    expect(first.hashedBytes, greaterThan(0));
    final set = (await KnowledgePackSet.open(first.usable)).valueOrNull!;
    await set.close();

    final second = await checkBundledPacks(
        directory: dir, appVersion: '1.0.0', stateFile: state);
    expect(second.hashedBytes, 0);
    expect(second.usable.length, packIds.length);

    final update = await checkBundledPacks(
        directory: dir, appVersion: '1.1.0', stateFile: state);
    expect(update.hashedBytes, first.hashedBytes);
  });

  // Feature: release-readiness, Property RR2: Bundled packs
  // **Validates: Requirements 3.1**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'damaged and missing packs, and the packs that need them, are left '
      'out and reported; the others open; a second start of the same version '
      'reads no verified file', (seed) async {
    final rnd = Random(seed);
    final dir = copyBundle('r$seed');
    final byId = entries(dir);
    final broken = <String, BundledPackIssue>{};
    for (final id in packIds) {
      final f = File('${dir.path}/${byId[id]!['file']}');
      switch (rnd.nextInt(6)) {
        case 0:
          f.deleteSync();
          broken[id] = BundledPackIssue.missing;
        case 1:
          // Same size, one byte changed: only the checksum can tell.
          final bytes = f.readAsBytesSync();
          final i = rnd.nextInt(bytes.length);
          bytes[i] = bytes[i] ^ 0xff;
          f.writeAsBytesSync(bytes);
          broken[id] = BundledPackIssue.damaged;
        case 2:
          f.writeAsBytesSync([1, 2, 3], mode: FileMode.append);
          broken[id] = BundledPackIssue.damaged;
        default:
      }
    }
    // Expected: broken packs, then everything that depends on them.
    final out = {...broken.keys};
    var changed = true;
    while (changed) {
      changed = false;
      for (final id in packIds) {
        if (out.contains(id)) continue;
        final deps = [for (final d in byId[id]!['dependsOn'] as List) '$d'];
        if (deps.any(out.contains)) {
          out.add(id);
          changed = true;
        }
      }
    }

    final state = File('${tmp.path}/r$seed-state.json');
    final check = await checkBundledPacks(
        directory: dir, appVersion: '1.0.0', stateFile: state);
    final reported = {for (final p in check.problems) p.packId: p.issue};
    expect(reported.keys.toSet(), out);
    for (final MapEntry(key: id, value: issue) in broken.entries) {
      expect(reported[id], issue);
    }
    for (final id in out.difference(broken.keys.toSet())) {
      expect(reported[id], BundledPackIssue.dependencyUnavailable);
    }
    final usableNames = {for (final f in check.usable) f.uri.pathSegments.last};
    expect(usableNames, {
      for (final id in packIds)
        if (!out.contains(id)) byId[id]!['file'] as String,
    });
    if (check.usable.isNotEmpty) {
      final set = await KnowledgePackSet.open(check.usable);
      expect(set.isSuccess, isTrue);
      await set.valueOrNull!.close();
    }

    // Second start: verified packs are not read again; broken ones are.
    final again = await checkBundledPacks(
        directory: dir, appVersion: '1.0.0', stateFile: state);
    final brokenSameSize = [
      for (final MapEntry(key: id, value: issue) in broken.entries)
        if (issue == BundledPackIssue.damaged &&
            File('${dir.path}/${byId[id]!['file']}').lengthSync() ==
                byId[id]!['size'])
          byId[id]!['size'] as int,
    ];
    expect(again.hashedBytes, brokenSameSize.fold<int>(0, (a, b) => a + b));
    expect({for (final p in again.problems) p.packId}, out);
    dir.deleteSync(recursive: true);
  });
}
