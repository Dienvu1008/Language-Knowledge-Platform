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

/// One artwork to write into a media pack (media design M6), stored once
/// and linked to Lexemes by [MediaPackLink].
final class MediaPackArtwork {
  MediaPackArtwork({
    required this.mediaAssetId,
    required this.mediaType,
    required this.bytes,
    required this.licenseId,
    required this.credit,
    required this.sourceReference,
  });

  /// For example `noto-emoji:1f415`.
  final String mediaAssetId;

  /// For example `image/svg+xml`.
  final String mediaType;
  final Uint8List bytes;
  final String licenseId;
  final String credit;
  final String sourceReference;
}

/// A picture of a Lexeme: artwork [mediaAssetId] at [rank] (0 first).
final class MediaPackLink {
  MediaPackLink(
      {required this.lexemeId, required this.mediaAssetId, this.rank = 0});

  final String lexemeId;
  final String mediaAssetId;
  final int rank;
}

/// Creates the `media_data` and `illustration` tables in [schema] of [db]
/// (pack format 7). Pictures are read by lexeme; `rank` orders them.
void createMediaTables(sqlite.Database db, {String schema = 'main'}) {
  db.execute('CREATE TABLE IF NOT EXISTS $schema.media_data ('
      'media_asset_id TEXT NOT NULL PRIMARY KEY REFERENCES media_asset (id), '
      'data BLOB NOT NULL)');
  db.execute('CREATE TABLE IF NOT EXISTS $schema.illustration ('
      'lexeme_id TEXT NOT NULL, '
      'media_asset_id TEXT NOT NULL REFERENCES media_asset (id), '
      'rank INTEGER NOT NULL, PRIMARY KEY (lexeme_id, media_asset_id))');
  db.execute('CREATE INDEX IF NOT EXISTS $schema.idx_illustration_lexeme '
      'ON illustration (lexeme_id, rank)');
}

/// Writes the media pack `<language>-media` with [artworks] and [links]
/// into [directory] (media design M5, M6): the Knowledge_Database schema
/// with only `language`, `media_asset`, `media_data`, `illustration` and
/// `pack_info` filled, so that `PackManager` and `KnowledgePackSet` handle
/// it like any pack. It depends on `<language>-core`, whose lexemes the
/// links name (a Soft_Reference). Artwork no link uses is not written. The
/// same input gives a byte-identical file. Returns the pack with its
/// catalog entry; [sources] are listed in it.
Future<SplitPack> writeMediaPack({
  required Directory directory,
  required LanguageCode language,
  required String version,
  required String sourceRelease,
  required List<MediaPackArtwork> artworks,
  required List<MediaPackLink> links,
  List<Object?> sources = const [],
}) async {
  directory.createSync(recursive: true);
  final packId = PackInfo.idOf(language, PackTier.media);
  final deps = [PackInfo.idOf(language, PackTier.core)];
  final file = File('${directory.path}${Platform.pathSeparator}'
      '${packFileName(packId, version)}');
  for (final suffix in ['', '-journal', '-wal', '-shm']) {
    final f = File('${file.path}$suffix');
    if (f.existsSync()) f.deleteSync();
  }

  final byId = <String, MediaPackArtwork>{};
  for (final a in artworks) {
    if (byId.containsKey(a.mediaAssetId)) {
      throw ArgumentError.value(a.mediaAssetId, 'artworks', 'duplicate id');
    }
    if (a.bytes.isEmpty ||
        a.mediaType.isEmpty ||
        a.licenseId.isEmpty ||
        a.credit.isEmpty ||
        a.sourceReference.isEmpty) {
      throw ArgumentError.value(a.mediaAssetId, 'artworks',
          'an artwork needs bytes, a media type, a license, a credit and a '
              'source');
    }
    byId[a.mediaAssetId] = a;
  }
  final pairs = <String>{};
  for (final l in links) {
    if (!byId.containsKey(l.mediaAssetId)) {
      throw ArgumentError.value(l.mediaAssetId, 'links', 'unknown artwork');
    }
    if (!pairs.add('${l.lexemeId}\u0000${l.mediaAssetId}')) {
      throw ArgumentError.value(l.lexemeId, 'links', 'duplicate link');
    }
  }
  final used = {for (final l in links) l.mediaAssetId}.toList()..sort();
  final ordered = [...links]..sort((a, b) {
      final l = a.lexemeId.compareTo(b.lexemeId);
      if (l != 0) return l;
      final r = a.rank.compareTo(b.rank);
      return r != 0 ? r : a.mediaAssetId.compareTo(b.mediaAssetId);
    });

  final kdb = KnowledgeDatabase(NativeDatabase(file,
      setup: (raw) => raw.execute('PRAGMA synchronous = OFF')));
  try {
    await kdb.customSelect('SELECT 1').get();
  } finally {
    await kdb.close();
  }

  final db = sqlite.sqlite3.open(file.path);
  final Map<String, int> counts;
  final List<String> licenses;
  try {
    db.execute('PRAGMA synchronous = OFF');
    db.execute('BEGIN');
    db.execute(
        'INSERT INTO language VALUES (?, ?)', [language.tag, language.tag]);
    createMediaTables(db);
    final asset = db.prepare('INSERT INTO media_asset (id, media_type, '
        'license_id, attribution_text, source_reference) VALUES (?, ?, ?, ?, ?)');
    final data =
        db.prepare('INSERT INTO media_data (media_asset_id, data) VALUES (?, ?)');
    final link = db.prepare('INSERT INTO illustration (lexeme_id, '
        'media_asset_id, rank) VALUES (?, ?, ?)');
    try {
      for (final id in used) {
        final a = byId[id]!;
        asset.execute([id, a.mediaType, a.licenseId, a.credit,
            a.sourceReference]);
        data.execute([id, a.bytes]);
      }
      for (final l in ordered) {
        link.execute([l.lexemeId, l.mediaAssetId, l.rank]);
      }
    } finally {
      asset.close();
      data.close();
      link.close();
    }
    db.execute('INSERT INTO pack_info (pack_id, pack_version, language_code, '
        'tier, depends_on, source_release, format_version) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)', [
      packId,
      version,
      language.tag,
      PackTier.media.name,
      jsonEncode(deps),
      sourceRelease,
      KnowledgeDatabase.mediaPackFormatVersion,
    ]);
    // The pack's own credits (release-readiness R2).
    final listed = manifestSources(sources);
    writePackSources(
        db, listed.isEmpty ? await fallbackPackSources(sqliteRows(db)) : listed);
    db.execute('COMMIT');
    db.execute('PRAGMA journal_mode = DELETE');
    db.execute('VACUUM');
    int count(String sql) => db.select(sql).first.columnAt(0) as int;
    counts = {
      'illustration': count('SELECT count(*) FROM illustration'),
      'lexeme': count('SELECT count(DISTINCT lexeme_id) FROM illustration'),
      'mediaAsset': count('SELECT count(*) FROM media_asset'),
      'mediaBytes':
          count('SELECT coalesce(sum(length(data)), 0) FROM media_data'),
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
    tier: PackTier.media,
    dependsOn: deps,
    sourceRelease: sourceRelease,
    formatVersion: KnowledgeDatabase.mediaPackFormatVersion,
  );
  return SplitPack(info, file, {
    'packId': packId,
    'version': version,
    'language': language.tag,
    'tier': PackTier.media.name,
    'dependsOn': deps,
    'file': file.uri.pathSegments.last,
    'size': file.lengthSync(),
    'sha256': digest.toString(),
    'counts': counts,
    'licenses': licenses,
    if (sources.isNotEmpty) 'sources': sources,
  });
}
