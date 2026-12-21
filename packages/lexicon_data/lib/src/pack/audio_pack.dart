import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../knowledge/knowledge_database.dart' show KnowledgeDatabase;
import 'pack_info.dart';
import 'pack_source.dart';
import 'pack_splitter.dart' show SplitPack, packFileName;

/// One recording to write into an audio pack (pm-2-audio D8).
final class AudioPackClip {
  AudioPackClip({
    required this.mediaAssetId,
    required this.lexemeId,
    required this.bytes,
    required this.licenseId,
    required this.credit,
    required this.sourceReference,
    this.region,
    this.durationMs,
    this.rank = 0,
  });

  final String mediaAssetId;
  final String lexemeId;
  final Uint8List bytes;
  final String licenseId;
  final String credit;
  final String sourceReference;
  final String? region;
  final int? durationMs;

  /// Order among the clips of one lexeme (0 first).
  final int rank;
}

/// Creates the `audio_clip` table in [schema] of [db] (pack format 6).
/// Clips are read by lexeme; `rank` orders a lexeme's clips.
void createAudioClipTable(sqlite.Database db, {String schema = 'main'}) {
  db.execute('CREATE TABLE IF NOT EXISTS $schema.audio_clip ('
      'media_asset_id TEXT NOT NULL PRIMARY KEY REFERENCES media_asset (id), '
      'lexeme_id TEXT NOT NULL, region TEXT, duration_ms INTEGER, '
      'rank INTEGER NOT NULL, data BLOB NOT NULL)');
  db.execute('CREATE INDEX IF NOT EXISTS $schema.idx_audio_clip_lexeme '
      'ON audio_clip (lexeme_id, rank)');
}

/// Writes the audio pack `<language>-audio` with [clips] into [directory]
/// (pm-2-audio D3, D8): the Knowledge_Database schema with only
/// `language`, `media_asset`, `audio_clip` and `pack_info` filled, so that
/// `PackManager` and `KnowledgePackSet` handle it like any pack. It depends
/// on `<language>-core`, whose lexemes the clips belong to (a
/// Soft_Reference). The same input gives a byte-identical file. Returns the
/// pack with its catalog entry; [sources] are listed in it.
Future<SplitPack> writeAudioPack({
  required Directory directory,
  required LanguageCode language,
  required String version,
  required String sourceRelease,
  required List<AudioPackClip> clips,
  List<Object?> sources = const [],
}) async {
  directory.createSync(recursive: true);
  final packId = PackInfo.idOf(language, PackTier.audio);
  final deps = [PackInfo.idOf(language, PackTier.core)];
  final file = File('${directory.path}${Platform.pathSeparator}'
      '${packFileName(packId, version)}');
  for (final suffix in ['', '-journal', '-wal', '-shm']) {
    final f = File('${file.path}$suffix');
    if (f.existsSync()) f.deleteSync();
  }
  final kdb = KnowledgeDatabase(NativeDatabase(file,
      setup: (raw) => raw.execute('PRAGMA synchronous = OFF')));
  try {
    await kdb.customSelect('SELECT 1').get();
  } finally {
    await kdb.close();
  }

  final ids = <String>{};
  for (final c in clips) {
    if (!ids.add(c.mediaAssetId)) {
      throw ArgumentError.value(c.mediaAssetId, 'clips', 'duplicate id');
    }
    if (c.bytes.isEmpty || c.licenseId.isEmpty || c.credit.isEmpty) {
      throw ArgumentError.value(c.mediaAssetId, 'clips',
          'a clip needs bytes, a license and a credit');
    }
  }
  final ordered = [...clips]..sort((a, b) {
      final l = a.lexemeId.compareTo(b.lexemeId);
      if (l != 0) return l;
      final r = a.rank.compareTo(b.rank);
      return r != 0 ? r : a.mediaAssetId.compareTo(b.mediaAssetId);
    });

  final db = sqlite.sqlite3.open(file.path);
  final Map<String, int> counts;
  final List<String> licenses;
  try {
    db.execute('PRAGMA synchronous = OFF');
    db.execute('BEGIN');
    db.execute('INSERT INTO language VALUES (?, ?)', [language.tag, language.tag]);
    createAudioClipTable(db);
    final asset = db.prepare('INSERT INTO media_asset (id, media_type, '
        'license_id, attribution_text, source_reference) VALUES (?, ?, ?, ?, ?)');
    final clip = db.prepare('INSERT INTO audio_clip (media_asset_id, '
        'lexeme_id, region, duration_ms, rank, data) VALUES (?, ?, ?, ?, ?, ?)');
    try {
      for (final c in ordered) {
        asset.execute([
          c.mediaAssetId, 'audio/mpeg', c.licenseId, c.credit,
          c.sourceReference,
        ]);
        clip.execute([
          c.mediaAssetId, c.lexemeId,
          (c.region?.isEmpty ?? true) ? null : c.region,
          c.durationMs, c.rank, c.bytes,
        ]);
      }
    } finally {
      asset.close();
      clip.close();
    }
    db.execute('INSERT INTO pack_info (pack_id, pack_version, language_code, '
        'tier, depends_on, source_release, format_version) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)', [
      packId,
      version,
      language.tag,
      PackTier.audio.name,
      jsonEncode(deps),
      sourceRelease,
      KnowledgeDatabase.audioPackFormatVersion,
    ]);
    // The pack's own credits (release-readiness R2).
    final listed = manifestSources(sources);
    writePackSources(
        db, listed.isEmpty ? await fallbackPackSources(sqliteRows(db)) : listed);
    db.execute('COMMIT');
    db.execute('PRAGMA journal_mode = DELETE');
    db.execute('VACUUM');
    counts = {
      'audioClip':
          db.select('SELECT count(*) FROM audio_clip').first.columnAt(0) as int,
      'audioBytes': db
              .select('SELECT coalesce(sum(length(data)), 0) FROM audio_clip')
              .first
              .columnAt(0) as int,
      'lexeme': db
          .select('SELECT count(DISTINCT lexeme_id) FROM audio_clip')
          .first
          .columnAt(0) as int,
      'mediaAsset':
          db.select('SELECT count(*) FROM media_asset').first.columnAt(0) as int,
    };
    licenses = [
      for (final r in db.select(
          'SELECT DISTINCT license_id FROM media_asset ORDER BY 1'))
        r.columnAt(0) as String,
    ];
  } finally {
    db.close();
  }
  final digest = await sha256.bind(file.openRead()).first;
  final info = PackInfo(
    packId: packId,
    packVersion: version,
    language: language,
    tier: PackTier.audio,
    dependsOn: deps,
    sourceRelease: sourceRelease,
    formatVersion: KnowledgeDatabase.audioPackFormatVersion,
  );
  return SplitPack(info, file, {
    'packId': packId,
    'version': version,
    'language': language.tag,
    'tier': PackTier.audio.name,
    'dependsOn': deps,
    'file': file.uri.pathSegments.last,
    'size': file.lengthSync(),
    'sha256': digest.toString(),
    'counts': counts,
    'licenses': licenses,
    if (sources.isNotEmpty) 'sources': sources,
  });
}
