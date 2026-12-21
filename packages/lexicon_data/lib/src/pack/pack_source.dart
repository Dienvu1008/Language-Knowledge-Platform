import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// The sources of a pack inside the pack file (release-readiness R2), so a
/// pack copied alone keeps its credits. An optional table: readers detect
/// it by name; packs without it fall back to [fallbackPackSources].
const packSourceTable = 'pack_source';

/// Creates `pack_source` in [schema] of [db].
void createPackSourceTable(sqlite.Database db, {String schema = 'main'}) {
  db.execute('CREATE TABLE IF NOT EXISTS $schema.$packSourceTable ('
      'name TEXT NOT NULL, version TEXT NOT NULL, kind TEXT NOT NULL, '
      'license_id TEXT NOT NULL, license_url TEXT NOT NULL, '
      'attribution TEXT NOT NULL, source_url TEXT NOT NULL, '
      'PRIMARY KEY (name, version, kind, license_id)) WITHOUT ROWID');
}

/// Replaces the rows of `pack_source` in [schema] of [db] with [sources]
/// (merged by [DataSource.key], the first attribution kept).
void writePackSources(sqlite.Database db, List<DataSource> sources,
    {String schema = 'main'}) {
  createPackSourceTable(db, schema: schema);
  db.execute('DELETE FROM $schema.$packSourceTable');
  final seen = <String>{};
  final stmt = db.prepare('INSERT INTO $schema.$packSourceTable VALUES '
      '(?, ?, ?, ?, ?, ?, ?)');
  try {
    for (final s in sources) {
      if (!seen.add(s.key)) continue;
      stmt.execute([
        s.name, s.version, s.kind, s.licenseId, s.licenseUrl, s.attribution,
        s.sourceUrl,
      ]);
    }
  } finally {
    stmt.close();
  }
}

/// Runs a query and returns its rows; lets the same reads work on a
/// `sqlite3` database (builds, tools) and through drift (apps).
typedef SqlRows = Future<List<Map<String, Object?>>> Function(String sql,
    [List<Object?> args]);

/// [SqlRows] over a `sqlite3` database.
SqlRows sqliteRows(sqlite.Database db) =>
    (sql, [args = const []]) async => db.select(sql, args);

Future<bool> _has(SqlRows q, String table) async => (await q(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
        [table]))
    .isNotEmpty;

/// The rows of `pack_source`, sorted; empty without the table.
Future<List<DataSource>> readPackSources(SqlRows q) async {
  if (!await _has(q, packSourceTable)) return const [];
  return [
    for (final r in await q('SELECT name, version, kind, license_id, '
        'license_url, attribution, source_url FROM $packSourceTable '
        'ORDER BY kind, name, version, license_id'))
      DataSource(
        name: r['name'] as String,
        version: r['version'] as String,
        kind: r['kind'] as String,
        licenseId: r['license_id'] as String,
        licenseUrl: r['license_url'] as String,
        attribution: r['attribution'] as String,
        sourceUrl: r['source_url'] as String,
      ),
  ];
}

/// Names and home pages of the import sources, by provenance source name.
/// Unknown sources keep their source name and no URL.
const _knownSources = <String, (String, String)>{
  'kaikki-enwiktionary': ('English Wiktionary (via Kaikki.org)', 'https://kaikki.org/'),
  'kaikki-viwiktionary': ('Vietnamese Wiktionary (via Kaikki.org)', 'https://kaikki.org/'),
  'kaikki-dewiktionary': ('German Wiktionary (via Kaikki.org)', 'https://kaikki.org/'),
  'kaikki-zhwiktionary': ('Chinese Wiktionary (via Kaikki.org)', 'https://kaikki.org/'),
  'kaikki': ('Wiktionary (via Kaikki.org)', 'https://kaikki.org/'),
  'cedict': ('CC-CEDICT', 'https://www.mdbg.net/chinese/dictionary?page=cc-cedict'),
  'tatoeba': ('Tatoeba', 'https://tatoeba.org/'),
};

/// The content sources of a dictionary pack, from every `source_record`
/// row: one per source, dataset version and license. A group whose records
/// carry different texts (each Tatoeba sentence names its author) gets a
/// collective credit. Reads the whole table; for builds and tools.
Future<List<DataSource>> contentSources(SqlRows q) async {
  if (!await _has(q, 'source_record')) return const [];
  final hasShared = await _has(q, 'source_attribution');
  final text = hasShared
      ? "CASE WHEN s.attribution_text = '' THEN a.attribution_text "
          'ELSE s.attribution_text END'
      : 's.attribution_text';
  final join = hasShared
      ? ' LEFT JOIN source_attribution a ON a.source_name = s.source_name '
          'AND a.dataset_version = s.dataset_version '
          'AND a.license_id = s.license_id '
          'AND a.language_code = s.language_code'
      : '';
  final rows = await q('SELECT s.source_name, s.dataset_version, '
      's.license_id, count(DISTINCT $text) AS n, min($text) AS t '
      'FROM source_record s$join GROUP BY 1, 2, 3 ORDER BY 1, 2, 3');
  return [for (final r in rows) _content(r['source_name'] as String,
      r['dataset_version'] as String, r['license_id'] as String,
      (r['n'] as int) == 1 ? (r['t'] as String? ?? '') : null)];
}

/// The credit of a source whose records each name their own author.
const _collectiveCredits = <String, String>{
  'tatoeba': 'Sentences from Tatoeba (https://tatoeba.org); each sentence '
      'names its author.',
};

DataSource _content(String source, String version, String license,
    String? sharedText) {
  final (name, url) = _knownSources[source] ?? (source, '');
  return DataSource(
    name: name,
    version: version,
    kind: 'content',
    licenseId: license,
    attribution: sharedText != null && sharedText.isNotEmpty
        ? sharedText
        : _collectiveCredits[source] ?? '$name; each record names its author.',
    sourceUrl: url,
  );
}

/// The sources of a pack without `pack_source`, from small tables only, so
/// it is fast on a device: `source_attribution` (dictionary packs) and the
/// licenses of `media_asset` (audio and media packs).
Future<List<DataSource>> fallbackPackSources(SqlRows q) async {
  final out = <DataSource>[];
  if (await _has(q, 'source_attribution')) {
    for (final r in await q('SELECT DISTINCT source_name, dataset_version, '
        'license_id, attribution_text FROM source_attribution ORDER BY 1, 2, 3')) {
      out.add(_content(r['source_name'] as String, r['dataset_version'] as String,
          r['license_id'] as String, r['attribution_text'] as String));
    }
  }
  final kind = await _has(q, 'audio_clip')
      ? 'audio'
      : await _has(q, 'illustration')
          ? 'media'
          : null;
  if (kind != null) {
    for (final r in await q('SELECT DISTINCT license_id FROM media_asset '
        'ORDER BY 1')) {
      final audio = kind == 'audio';
      out.add(DataSource(
        name: audio ? 'Wikimedia Commons' : 'Noto Emoji',
        kind: kind,
        licenseId: r['license_id'] as String,
        attribution: audio
            ? 'Pronunciation recordings from Wikimedia Commons; each recording '
                'names its author and license.'
            : 'Pictures; each names its source and license.',
        sourceUrl: audio
            ? 'https://commons.wikimedia.org/'
            : 'https://github.com/googlefonts/noto-emoji',
      ));
    }
  }
  return out;
}

final _url = RegExp(r'https?://[^\s),;]+');

/// Credits wordfreq's own terms ask for (its README, checked 2026-12-21):
/// SUBTLEX was licensed to wordfreq on the condition that derived works
/// credit its authors; OpenSubtitles asks for attribution; Google Books
/// Ngrams asks for an acknowledgement and a link.
const _wordfreqCredits = 'Includes the SUBTLEX word lists by Marc Brysbaert '
    'et al. (http://crr.ugent.be/programs-data/subtitle-frequencies), data '
    'from OpenSubtitles (http://www.opensubtitles.org/) and from the Google '
    'Books Ngram Viewer (http://books.google.com/ngrams).';

/// [DataSource]s from the `sources` entries of a pack manifest
/// (`{kind, files, license, attribution}`, license a string or a list): one
/// row per license. Selection inputs (`wordfreq`, `curated`, `tatoeba`
/// counts) get kind `selection`.
List<DataSource> manifestSources(List<Object?> sources) {
  final out = <DataSource>[];
  for (final e in sources) {
    if (e is! Map) continue;
    final kind = '${e['kind'] ?? ''}';
    final files = [for (final f in (e['files'] as List?) ?? const []) '$f'];
    final attribution = '${e['attribution'] ?? ''}';
    final licenses = switch (e['license']) {
      final List<Object?> l => [for (final x in l) '$x'],
      final String s => [s],
      _ => const <String>[],
    };
    final url = _url.firstMatch(attribution)?.group(0) ?? '';
    final (String name, String version, String outKind, String sourceUrl) =
        switch (kind) {
      'wordfreq' || 'wordfreq-syllables' =>
        ('wordfreq', files.join(', '), 'selection',
            'https://github.com/rspeer/wordfreq'),
      'tatoeba' => ('Tatoeba (sentence counts)', files.join(', '), 'selection',
          'https://tatoeba.org/'),
      'curated' => (
          attribution.contains(' by ')
              ? attribution.substring(0, attribution.indexOf(' by '))
              : files.join(', '),
          files.join(', '),
          'selection',
          url
        ),
      'audio' => ('Wikimedia Commons', '', 'audio',
          'https://commons.wikimedia.org/'),
      'media' => (_nameOf(files), _versionOf(files), 'media',
          'https://github.com/googlefonts/noto-emoji'),
      'annotations' => ('Unicode CLDR', files.join(', '), 'annotations',
          'https://cldr.unicode.org/'),
      _ => (files.isEmpty ? kind : files.join(', '), '', kind, url),
    };
    final credit = name == 'wordfreq' && !attribution.contains('SUBTLEX')
        ? '$attribution $_wordfreqCredits'
        : attribution;
    for (final l in licenses) {
      out.add(DataSource(
        name: name,
        version: version,
        kind: outKind,
        licenseId: l,
        attribution: credit,
        sourceUrl: sourceUrl,
      ));
    }
  }
  return out;
}

/// "Noto Emoji v2026-09-24-unicode18_0" -> "Noto Emoji".
String _nameOf(List<String> files) {
  if (files.isEmpty) return 'media';
  final i = files.first.lastIndexOf(' ');
  return i < 0 ? files.first : files.first.substring(0, i);
}

String _versionOf(List<String> files) {
  if (files.isEmpty) return '';
  final i = files.first.lastIndexOf(' ');
  return i < 0 ? '' : files.first.substring(i + 1);
}

/// Merges the source lists of several packs: one [DataSource] per
/// [DataSource.key], with the sorted Pack_Ids that hold it, sorted by kind,
/// name, version and license.
List<DataSource> mergeDataSources(Map<String, List<DataSource>> byPack) {
  final first = <String, DataSource>{};
  final packs = <String, Set<String>>{};
  for (final packId in byPack.keys.toList()..sort()) {
    for (final s in byPack[packId]!) {
      first.putIfAbsent(s.key, () => s);
      (packs[s.key] ??= {}).add(packId);
    }
  }
  final out = [
    for (final e in first.entries)
      e.value.withPacks(packs[e.key]!.toList()..sort()),
  ]..sort((a, b) {
      for (final c in [
        a.kind.compareTo(b.kind),
        a.name.compareTo(b.name),
        a.version.compareTo(b.version),
        a.licenseId.compareTo(b.licenseId),
      ]) {
        if (c != 0) return c;
      }
      return 0;
    });
  return out;
}
