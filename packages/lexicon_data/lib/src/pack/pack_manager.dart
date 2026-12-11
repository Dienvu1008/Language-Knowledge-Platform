import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../install/knowledge_database_installer.dart';
import '../install/orphan_resolver.dart';
import '../user/user_database.dart';
import '../user/user_database_migrator.dart';
import 'knowledge_pack_set.dart';
import 'pack_catalog.dart';
import 'pack_info.dart';

/// Installs, updates and removes pack files in [packDirectory]
/// (language-packs Requirement 5, decision D7).
///
/// Run it while the SDK is closed: open files cannot be replaced or deleted
/// on every platform. Each pack is stored as `<packId>.sqlite`; its version
/// is in `pack_info`. After every change saved vocabulary is resolved
/// against the whole remaining Pack_Set: items whose sense is in no pack
/// are orphaned with their snapshot, never deleted, and come back when a
/// pack holding the sense is installed again.
final class PackManager {
  /// [userDatabase] is the User_Database file whose saved vocabulary is
  /// resolved after each change; it is opened (and migrated) for that and
  /// closed again. Without it no saved vocabulary is touched.
  PackManager({
    required this.packDirectory,
    this.userDatabase,
    OrphanResolver resolver = const OrphanResolver(),
    LkpLogger logger = const NoopLogger(),
  })  : _resolver = resolver,
        _logger = logger;

  final Directory packDirectory;
  final File? userDatabase;
  final OrphanResolver _resolver;
  final LkpLogger _logger;

  static const _noResolution = OrphanResolution(
      unchanged: 0, repointed: 0, orphaned: 0, remapDegraded: false);

  /// Opens the User_Database, or returns null when none is configured.
  Future<Result<UserDatabase?, LkpError>> _openUser() async {
    final f = userDatabase;
    if (f == null) return const Success(null);
    final r = await UserDatabaseMigrator().open(f);
    return switch (r) {
      Success(:final value) => Success(value),
      Failure(:final error) => Failure(error),
    };
  }

  File _fileOf(String packId) =>
      File('${packDirectory.path}${Platform.pathSeparator}$packId.sqlite');

  /// Installed packs in pack order. Files that are not packs are ignored.
  List<PackInfo> installed() => [for (final e in _scan()) e.$1];

  /// The installed pack files in pack order, for `openPacks`.
  List<File> installedFiles() => [for (final e in _scan()) e.$2];

  List<(PackInfo, File)> _scan() {
    if (!packDirectory.existsSync()) return const [];
    final out = <(PackInfo, File)>[];
    for (final f in packDirectory.listSync().whereType<File>()) {
      if (!f.path.endsWith('.sqlite')) continue;
      final info = _readInfo(f);
      if (info != null) out.add((info, f));
    }
    out.sort((a, b) => KnowledgePackSet.comparePacks(a.$1, b.$1));
    return out;
  }

  static PackInfo? _readInfo(File f) {
    sqlite.Database? db;
    try {
      db = sqlite.sqlite3.open(f.path, mode: sqlite.OpenMode.readOnly);
      return PackInfo.readRaw(db).valueOrNull;
    } on Object {
      return null;
    } finally {
      db?.dispose();
    }
  }

  /// Installs or updates one pack from the local file [candidate], listed in
  /// the catalog as [entry] (Requirement 5.1). The file's SHA-256 must equal
  /// `entry.sha256`, its `pack_info` must name `entry.packId` and
  /// `entry.version`, and each dependency must be installed or in
  /// [installingWith]. On any failure the previous file and the Pack_Set are
  /// unchanged (Requirement 5.2).
  Future<Result<InstallReport, LkpError>> install(
      File candidate, CatalogEntry entry,
      {Set<String> installingWith = const {}}) async {
    if (!candidate.existsSync()) {
      return const Failure(
          ValidationError('Pack file not found.', field: 'candidate'));
    }
    final expected = entry.sha256.toLowerCase();
    if (await KnowledgeDatabaseInstaller.sha256Of(candidate) != expected) {
      return _reject(entry.packId, 'checksum_mismatch');
    }
    final info = _readInfo(candidate);
    if (info == null ||
        info.packId != entry.packId ||
        info.packVersion != entry.version) {
      return _reject(entry.packId, 'pack_info_mismatch');
    }
    final present = {for (final p in installed()) p.packId, ...installingWith};
    final missing = [
      for (final d in info.dependsOn)
        if (!present.contains(d)) d,
    ];
    if (missing.isNotEmpty) {
      return Failure(ValidationError(
          'Pack ${info.packId} needs ${missing.join(', ')}; install '
          '${missing.length == 1 ? 'it' : 'them'} first.',
          field: 'dependsOn'));
    }

    // Open the User_Database first, so a failure there leaves the packs
    // unchanged.
    final user = await _openUser();
    if (user case Failure(:final error)) return Failure(error);
    final udb = user.valueOrNull;
    try {
      final reason = await KnowledgeDatabaseInstaller.verifiedSwap(
        candidate: candidate,
        expectedSha256: expected,
        active: _fileOf(info.packId),
        isUsable: (tmp) => _readInfo(tmp)?.packId == info.packId,
      );
      if (reason != null) return _reject(entry.packId, reason);
      final resolution = await _resolve(udb);
      _logger.log(LogEvent(LogLevel.info, 'pack_installed', context: {
        'packId': SafeText(info.packId),
        'repointed': resolution.repointed,
        'orphaned': resolution.orphaned,
      }));
      return Success(
          InstallReport(checksum: expected, resolution: resolution));
    } finally {
      await udb?.close();
    }
  }

  /// Removes the pack [packId] and resolves saved vocabulary against the
  /// remaining packs. Refused while another installed pack depends on it
  /// (Requirement 5.3).
  Future<Result<OrphanResolution, LkpError>> remove(String packId) async {
    final packs = _scan();
    final target = [
      for (final (info, file) in packs)
        if (info.packId == packId) file,
    ];
    if (target.isEmpty) {
      return Failure(
          ValidationError('Pack $packId is not installed.', field: 'packId'));
    }
    final dependents = [
      for (final (info, _) in packs)
        if (info.dependsOn.contains(packId)) info.packId,
    ];
    if (dependents.isNotEmpty) {
      return Failure(ValidationError(
          'Pack $packId is needed by ${dependents.join(', ')}; remove '
          '${dependents.length == 1 ? 'it' : 'them'} first.',
          field: 'dependents'));
    }
    final user = await _openUser();
    if (user case Failure(:final error)) return Failure(error);
    final udb = user.valueOrNull;
    try {
      try {
        for (final f in target) {
          await f.delete();
        }
      } on FileSystemException {
        return Failure(ValidationError(
            'Could not delete pack $packId; close the SDK first.',
            field: 'packId'));
      }
      final resolution = await _resolve(udb);
      _logger.log(LogEvent(LogLevel.info, 'pack_removed', context: {
        'packId': SafeText(packId),
        'orphaned': resolution.orphaned,
      }));
      return Success(resolution);
    } finally {
      await udb?.close();
    }
  }

  Future<OrphanResolution> _resolve(UserDatabase? user) async {
    if (user == null) return _noResolution;
    final dbs = <sqlite.Database>[];
    try {
      for (final f in installedFiles()) {
        dbs.add(sqlite.sqlite3.open(f.path, mode: sqlite.OpenMode.readOnly));
      }
      return await _resolver.resolveAcross(user, dbs);
    } finally {
      for (final db in dbs) {
        db.dispose();
      }
    }
  }

  Result<InstallReport, LkpError> _reject(String packId, String reason) {
    _logger.log(LogEvent(LogLevel.warning, 'pack_install_rejected', context: {
      'packId': SafeText(packId),
      'reason': SafeText(reason),
    }));
    return Failure(ValidationError(
        'Pack $packId failed verification ($reason); the installed packs '
        'are unchanged.',
        field: 'pack'));
  }
}
