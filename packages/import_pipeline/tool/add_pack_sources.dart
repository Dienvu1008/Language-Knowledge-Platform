// Adds the `pack_source` table to packs built before it existed
// (release-readiness task 2.2, R2), without rebuilding them: content
// sources from `source_record`, the rest from the `sources` of each pack's
// catalog entry. Updates size and SHA-256 in `catalog.json` and in the
// `<pack>_manifest.json` files.
//
// Usage: dart run tool/add_pack_sources.dart --packs <dir> [--dry-run]
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:lexicon_core/lexicon_core.dart' show DataSource;
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart';

Future<void> main(List<String> args) async {
  final i = args.indexOf('--packs');
  if (i < 0 || i + 1 >= args.length) {
    stderr.writeln('Usage: dart run tool/add_pack_sources.dart --packs <dir> '
        '[--dry-run]');
    exitCode = 64;
    return;
  }
  final dir = Directory(args[i + 1]);
  final dryRun = args.contains('--dry-run');
  final catalogFile = File('${dir.path}/catalog.json');
  final catalog =
      jsonDecode(catalogFile.readAsStringSync()) as Map<String, Object?>;
  const enc = JsonEncoder.withIndent('  ');
  for (final entry in (catalog['packs']! as List).cast<Map<String, Object?>>()) {
    final packId = entry['packId']! as String;
    final file = File('${dir.path}/${entry['file']}');
    final sw = Stopwatch()..start();
    final db = sqlite3.open(file.path,
        mode: dryRun ? OpenMode.readOnly : OpenMode.readWrite);
    List<DataSource> sources;
    try {
      final listed = manifestSources((entry['sources'] as List?) ?? const []);
      final isMedia = db.select("SELECT 1 FROM sqlite_master WHERE type = "
          "'table' AND name IN ('audio_clip', 'illustration')").isNotEmpty;
      sources = isMedia
          ? (listed.isEmpty ? await fallbackPackSources(sqliteRows(db)) : listed)
          : [...await contentSources(sqliteRows(db)), ...listed];
      if (!dryRun) {
        db.execute('PRAGMA journal_mode = DELETE');
        db.execute('BEGIN');
        writePackSources(db, sources);
        db.execute('COMMIT');
      }
    } finally {
      db.close();
    }
    stdout.writeln('$packId: ${sources.length} sources (${sw.elapsed.inSeconds} s)');
    for (final s in sources) {
      stdout.writeln('    ${s.kind} | ${s.name} | ${s.version} | ${s.licenseId} '
          '| ${s.sourceUrl} | ${s.attribution}');
    }
    if (dryRun) continue;
    final digest = (await sha256.bind(file.openRead()).first).toString();
    entry['size'] = file.lengthSync();
    entry['sha256'] = digest;
    final manifest = File('${dir.path}/${packId}_manifest.json');
    if (manifest.existsSync()) {
      final m = jsonDecode(manifest.readAsStringSync()) as Map<String, Object?>;
      m['size'] = entry['size'];
      m['sha256'] = digest;
      manifest.writeAsStringSync('${enc.convert(m)}\n');
    }
  }
  if (!dryRun) catalogFile.writeAsStringSync('${enc.convert(catalog)}\n');
  stdout.writeln(dryRun ? 'dry run: nothing written' : 'wrote ${catalogFile.path}');
}
