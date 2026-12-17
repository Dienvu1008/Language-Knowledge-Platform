/// The audio pack build (pm-2-audio task 3.3): from a release, its
/// metadata and a selection to one `<lang>-audio` pack per language.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'audio_build.dart';
import 'commons.dart';

/// What happened to the recordings of one language.
final class AudioPackReport {
  AudioPackReport(this.language);

  final String language;
  int coreLexemes = 0;
  int lexemesWithRecordings = 0;
  int chosen = 0;
  int missingOnCommons = 0;
  int tooLong = 0;
  int notDownloadable = 0;
  int encodeFailures = 0;
  final skippedLicenses = <String, int>{};
  final licenses = <String, int>{};
  int clips = 0;
  int lexemesWithClips = 0;
  int bytes = 0;
  SplitPack? pack;

  Map<String, Object?> toJson() => {
        'language': language,
        'coreLexemes': coreLexemes,
        'lexemesWithRecordings': lexemesWithRecordings,
        'chosenRecordings': chosen,
        'missingOnCommons': missingOnCommons,
        'tooLong': tooLong,
        'notDownloadable': notDownloadable,
        'encodeFailures': encodeFailures,
        'skippedLicenses': skippedLicenses,
        'licenses': licenses,
        'clips': clips,
        'lexemesWithClips': lexemesWithClips,
        'bytes': bytes,
        if (pack != null) 'pack': pack!.manifest,
      };
}

/// Builds the audio packs of [languages] into [out] and returns one report
/// per language. [release] is the full release, [metadata] its
/// `release_metadata.sqlite`, [tiers] the selection's `tiers.tsv` (core
/// lexemes get recordings, D1). [commons], [downloads] and [encoded] keep
/// Commons answers, downloads and encodings between runs. [limit] keeps
/// only the first n core lexemes with recordings per language (for a quick
/// trial).
Future<List<AudioPackReport>> buildAudioPacks({
  required File release,
  required File metadata,
  required File tiers,
  required Directory out,
  required String version,
  required List<String> languages,
  required CommonsMetadata commons,
  required Mp3Downloads downloads,
  required EncodedCache encoded,
  int? limit,
  void Function(String)? log,
}) async {
  final core = <String>{
    for (final line in tiers.readAsLinesSync())
      if (line.split('\t') case [final id, 'core']) id,
  };
  final db = sqlite.sqlite3.open(release.path, mode: sqlite.OpenMode.readOnly);
  final reports = <AudioPackReport>[];
  String sourceRelease;
  try {
    // The connection is read-only, and so is everything attached to it.
    db.execute('ATTACH DATABASE ? AS meta', [metadata.path]);
    sourceRelease = switch (db.select(
        'SELECT version FROM dataset_release ORDER BY version DESC LIMIT 1')) {
      final rows when rows.isNotEmpty => rows.first.columnAt(0) as String,
      _ => version,
    };
    for (final lang in languages) {
      final sw = Stopwatch()..start();
      final report = AudioPackReport(lang);
      reports.add(report);
      final rows = [
        for (final r in db.select(
            'SELECT a.lexeme_id, l.lemma, a.file, a.region, a.rank '
            'FROM meta.lexeme_audio a JOIN main.lexeme l '
            'ON l.stable_id = a.lexeme_id WHERE l.language_code = ?',
            [lang]))
          (
            lexemeId: r.columnAt(0) as String,
            lemma: r.columnAt(1) as String,
            file: r.columnAt(2) as String,
            region: r.columnAt(3) as String,
            rank: r.columnAt(4) as int,
          ),
      ];
      final langCore = {
        for (final r in db.select(
            'SELECT stable_id FROM main.lexeme WHERE language_code = ?', [lang]))
          if (core.contains(r.columnAt(0))) r.columnAt(0) as String,
      };
      report.coreLexemes = langCore.length;
      var chosen = chooseRecordings(rows, langCore);
      if (limit != null) {
        final keep = ({for (final c in chosen) c.lexemeId}.toList()..sort())
            .take(limit)
            .toSet();
        chosen = [for (final c in chosen) if (keep.contains(c.lexemeId)) c];
      }
      report.lexemesWithRecordings = {for (final c in chosen) c.lexemeId}.length;
      report.chosen = chosen.length;
      log?.call('$lang: ${report.coreLexemes} core lexemes, '
          '${report.lexemesWithRecordings} with recordings, '
          '${chosen.length} recordings');

      final files = {for (final c in chosen) c.file}.toList()..sort();
      final infos = {
        for (final i in await commons.infoFor(files, progress: (done, total) {
          if (done % 1000 < commonsBatchSize || done == total) {
            log?.call('$lang: Commons metadata $done/$total');
          }
        }))
          i.file: i,
      };

      final clips = <AudioPackClip>[];
      var done = 0;
      for (final c in chosen) {
        done++;
        if (done % 500 == 0) {
          log?.call('$lang: $done/${chosen.length} recordings '
              '(${sw.elapsed.inMinutes} min)');
        }
        final info = infos[c.file]!;
        if (info.missing) {
          report.missingOnCommons++;
          continue;
        }
        final license = info.licenseId;
        if (license == null) {
          report.skippedLicenses[info.licenseShortName] =
              (report.skippedLicenses[info.licenseShortName] ?? 0) + 1;
          continue;
        }
        if ((info.durationSeconds ?? 0) > maxRecordingSeconds) {
          report.tooLong++;
          continue;
        }
        final mp3 = await downloads.get(c.file);
        if (mp3 == null) {
          report.notDownloadable++;
          continue;
        }
        final Uint8List bytes;
        try {
          bytes = await encoded.get(c.file, mp3);
        } on ProcessException catch (e) {
          report.encodeFailures++;
          log?.call('$lang: could not encode ${c.file}: ${e.message}');
          continue;
        }
        report.licenses[license] = (report.licenses[license] ?? 0) + 1;
        clips.add(AudioPackClip(
          mediaAssetId: 'commons:${c.file}#${c.lexemeId}',
          lexemeId: c.lexemeId,
          bytes: bytes,
          licenseId: license,
          credit: info.credit,
          sourceReference: info.pageUrl,
          region: c.region,
          durationMs: info.durationSeconds == null
              ? null
              : (info.durationSeconds! * 1000).round(),
          rank: c.rank,
        ));
      }
      report.clips = clips.length;
      report.lexemesWithClips = {for (final c in clips) c.lexemeId}.length;
      report.bytes = clips.fold(0, (n, c) => n + c.bytes.length);
      if (clips.isNotEmpty) {
        report.pack = await writeAudioPack(
          directory: out,
          language: LanguageCode(lang),
          version: version,
          sourceRelease: sourceRelease,
          clips: clips,
          sources: [
            {
              'kind': 'audio',
              'files': ['Wikimedia Commons'],
              'license': report.licenses.keys.toList()..sort(),
              'attribution': 'Pronunciation recordings from Wikimedia Commons; '
                  'each recording names its author and license.',
            },
          ],
        );
      }
      log?.call('$lang: ${report.clips} clips for ${report.lexemesWithClips} '
          'lexemes, ${(report.bytes / 1048576).toStringAsFixed(1)} MB '
          '(${sw.elapsed.inMinutes} min)');
    }
  } finally {
    db.dispose();
  }
  _updateCatalog(out, [for (final r in reports) if (r.pack != null) r.pack!]);
  File('${out.path}/audio_report.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert([for (final r in reports) r.toJson()])}\n');
  return reports;
}

/// Adds the audio packs to `catalog.json` of [out] (replacing earlier
/// entries with the same Pack_Id), or writes one with only them.
void _updateCatalog(Directory out, List<SplitPack> packs) {
  final file = File('${out.path}/catalog.json');
  Map<String, Object?> catalog = {'catalogVersion': 1, 'packs': <Object?>[]};
  if (file.existsSync()) {
    catalog = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  }
  final ids = {for (final p in packs) p.info.packId};
  final entries = [
    for (final e in (catalog['packs'] as List?) ?? const [])
      if (!ids.contains((e as Map)['packId'])) e,
    for (final p in packs) p.manifest,
  ];
  catalog['packs'] = entries;
  file.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(catalog)}\n');
}
