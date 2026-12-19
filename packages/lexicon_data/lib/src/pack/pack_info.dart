import 'dart:convert';

import 'package:drift/drift.dart' show QueryRow;
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../knowledge/knowledge_database.dart' show KnowledgeDatabase;

/// The tier of a pack (language-packs Requirement 1).
///
/// `ext` depends on the `core` pack of its language. `full` is a single-tier
/// pack. `audio` holds pronunciation recordings of the core Words and
/// depends on `core` (pm-2-audio D3, D8). `media` holds pictures of the
/// core Words and depends on `core` (media design M5, M6). `legacy` marks a
/// format 1 or 2 release file, or a full release, opened as one pack
/// (Requirement 6.1).
enum PackTier {
  core,
  ext,
  full,
  audio,
  legacy,
  media;

  /// Tiers a pack file can declare in `pack_info`.
  static const declarable = [core, ext, full, audio, media];

  static PackTier? tryParse(String name) {
    for (final t in declarable) {
      if (t.name == name) return t;
    }
    return null;
  }
}

/// Self-description of a pack, mirroring its `pack_info` row (format 3).
final class PackInfo {
  PackInfo({
    required this.packId,
    required this.packVersion,
    required this.tier,
    required this.sourceRelease,
    required this.formatVersion,
    this.language,
    List<String> dependsOn = const [],
    Set<LanguageCode>? languages,
  })  : dependsOn = List.unmodifiable(dependsOn),
        languages = Set.unmodifiable(
            languages ?? {if (language != null) language});

  /// Pack_Id of a legacy file.
  static const legacyId = 'legacy';

  /// `<language>-<tier>`, for example `en-core`.
  final String packId;
  final String packVersion;

  /// The pack's language; null only for a legacy pack.
  final LanguageCode? language;
  final PackTier tier;

  /// Pack_Ids this pack depends on, in sorted order.
  final List<String> dependsOn;

  /// Version of the full release the pack was split from.
  final String sourceRelease;
  final int formatVersion;

  /// Lexeme languages in the pack: [language] for a pack, every lexeme
  /// language for a legacy file.
  final Set<LanguageCode> languages;

  bool get isLegacy => tier == PackTier.legacy;

  /// The Pack_Id of [language] and [tier].
  static String idOf(LanguageCode language, PackTier tier) =>
      '${language.tag}-${tier.name}';

  /// Reads the pack description of [db].
  ///
  /// A file without a `pack_info` table (format 1 or 2), or with an empty one
  /// (a full release), is described as the pack [legacyId] with the lexeme
  /// languages of the file. A malformed `pack_info` gives a
  /// [DatabaseOpenError].
  static Future<Result<PackInfo, DatabaseOpenError>> read(
      KnowledgeDatabase db) async {
    try {
      final hasTable = await db.hasTable('pack_info');
      final rows = hasTable
          ? await db.customSelect('SELECT * FROM pack_info').get()
          : const <QueryRow>[];
      if (rows.isEmpty) {
        return Success(await _legacy(db, hasPackInfo: hasTable));
      }
      if (rows.length > 1) {
        return const Failure(
            DatabaseOpenError('pack_info must have exactly one row'));
      }
      return fromRow(rows.single.data);
    } catch (e) {
      return Failure(
          DatabaseOpenError('Could not read pack_info: ${e.runtimeType}'));
    }
  }

  /// Reads the `pack_info` row of a pack file through a plain SQLite
  /// connection. Returns null for a file without a `pack_info` row (not a
  /// pack) and a [DatabaseOpenError] for a malformed one.
  static Result<PackInfo?, DatabaseOpenError> readRaw(sqlite.Database db) {
    try {
      final hasTable = db.select("SELECT 1 FROM sqlite_master WHERE "
          "type = 'table' AND name = 'pack_info'").isNotEmpty;
      if (!hasTable) return const Success(null);
      final rows = db.select('SELECT * FROM pack_info');
      if (rows.isEmpty) return const Success(null);
      if (rows.length > 1) {
        return const Failure(
            DatabaseOpenError('pack_info must have exactly one row'));
      }
      return fromRow(rows.single);
    } catch (e) {
      return Failure(
          DatabaseOpenError('Could not read pack_info: ${e.runtimeType}'));
    }
  }

  /// Parses one `pack_info` row given as column name to value.
  static Result<PackInfo, DatabaseOpenError> fromRow(Map<String, Object?> r) {
    final packId = r['pack_id'];
    DatabaseOpenError bad(String why) =>
        DatabaseOpenError('Invalid pack_info of $packId: $why');
    final rawLang = r['language_code'];
    final rawTier = r['tier'];
    final rawDeps = r['depends_on'];
    final version = r['pack_version'];
    final source = r['source_release'];
    final format = r['format_version'];
    if (packId is! String ||
        rawLang is! String ||
        rawTier is! String ||
        rawDeps is! String ||
        version is! String ||
        source is! String ||
        format is! int) {
      return Failure(bad('column types'));
    }
    final lang = LanguageCode.parse(rawLang);
    if (lang is! Success<LanguageCode, ValidationError>) {
      return Failure(bad('language_code'));
    }
    final tier = PackTier.tryParse(rawTier);
    if (tier == null) return Failure(bad('tier'));
    if (packId != idOf(lang.value, tier)) return Failure(bad('pack_id'));
    final deps = _parseDeps(rawDeps);
    if (deps == null) return Failure(bad('depends_on'));
    return Success(PackInfo(
      packId: packId,
      packVersion: version,
      language: lang.value,
      tier: tier,
      dependsOn: deps,
      sourceRelease: source,
      formatVersion: format,
    ));
  }

  static List<String>? _parseDeps(String json) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is! List || decoded.any((e) => e is! String)) return null;
      return [...decoded.cast<String>()]..sort();
    } on FormatException {
      return null;
    }
  }

  static Future<PackInfo> _legacy(KnowledgeDatabase db,
      {required bool hasPackInfo}) async {
    // Distinct languages by index skip-scan: one seek per language instead of
    // a scan of every lexeme.
    final langs = await db.customSelect(
        'WITH RECURSIVE l(c) AS ('
        'SELECT min(language_code) FROM lexeme UNION ALL '
        'SELECT (SELECT min(language_code) FROM lexeme WHERE language_code > c) '
        'FROM l WHERE c IS NOT NULL) '
        'SELECT c FROM l WHERE c IS NOT NULL').get();
    final release = await db
        .customSelect(
            'SELECT version FROM dataset_release ORDER BY version DESC LIMIT 1')
        .get();
    final version =
        release.isEmpty ? '' : release.first.read<String>('version');
    return PackInfo(
      packId: legacyId,
      packVersion: version,
      tier: PackTier.legacy,
      sourceRelease: version,
      formatVersion: hasPackInfo
          ? 3
          : await db.hasTable('example_link')
              ? 2
              : 1,
      languages: {
        for (final r in langs)
          if (LanguageCode.parse(r.read<String>('c'))
              case Success(:final value))
            value
      },
    );
  }

  /// The `pack_info` fields as JSON (manifest and catalog form).
  Map<String, Object?> toJson() => {
        'packId': packId,
        'version': packVersion,
        'language': language?.tag,
        'tier': tier.name,
        'dependsOn': dependsOn,
        'sourceRelease': sourceRelease,
        'formatVersion': formatVersion,
      };

  @override
  bool operator ==(Object other) =>
      other is PackInfo &&
      other.packId == packId &&
      other.packVersion == packVersion &&
      other.language == language &&
      other.tier == tier &&
      _listEq(other.dependsOn, dependsOn) &&
      other.sourceRelease == sourceRelease &&
      other.formatVersion == formatVersion &&
      other.languages.length == languages.length &&
      other.languages.containsAll(languages);

  @override
  int get hashCode => Object.hash(packId, packVersion, language, tier,
      Object.hashAll(dependsOn), sourceRelease, formatVersion);

  @override
  String toString() => 'PackInfo($packId $packVersion)';
}

bool _listEq(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
