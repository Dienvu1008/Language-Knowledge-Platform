import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../user/user_database.dart';
import 'orphan_resolver.dart';

/// Result of a successful installation.
final class InstallReport {
  const InstallReport({required this.checksum, required this.resolution});

  /// Verified lowercase hex SHA-256 of the installed file.
  final String checksum;

  /// What happened to User_Database references after the swap.
  final OrphanResolution resolution;
}

/// Replaces the active Knowledge_Database file with a new Dataset_Release
/// (Requirements 3.8, 3.9, 3.10, 3.11).
///
/// Steps: verify the candidate SHA-256, copy it to `<active>.tmp`, re-verify
/// the copy and open it read-only, then atomically rename it over the active
/// file. Any failure before the rename deletes the temp file and leaves the
/// previous release untouched. After the swap [OrphanResolver] re-points or
/// orphans User_Database references.
final class KnowledgeDatabaseInstaller {
  KnowledgeDatabaseInstaller({
    OrphanResolver resolver = const OrphanResolver(),
    LkpLogger logger = const NoopLogger(),
  })  : _resolver = resolver,
        _logger = logger;

  final OrphanResolver _resolver;
  final LkpLogger _logger;

  /// Installs [candidate] as [active] if its SHA-256 equals [expectedSha256].
  ///
  /// [remapJson] optionally supplies the release's `id_remap.json`; otherwise
  /// the `id_remap` table inside the new database is used.
  Future<Result<InstallReport, LkpError>> install({
    required File candidate,
    required String expectedSha256,
    required File active,
    required UserDatabase userDatabase,
    String? remapJson,
  }) async {
    final expected = expectedSha256.trim().toLowerCase();
    if (!candidate.existsSync()) {
      return const Result.failure(
          ValidationError('Release file not found.', field: 'candidate'));
    }
    final reason = await verifiedSwap(
        candidate: candidate,
        expectedSha256: expected,
        active: active,
        isUsable: _isUsable);
    if (reason != null) return _reject(reason);

    final OrphanResolution resolution;
    final knowledge =
        sqlite.sqlite3.open(active.path, mode: sqlite.OpenMode.readOnly);
    try {
      resolution = await _resolver.resolve(userDatabase, knowledge,
          remapJson: remapJson);
    } finally {
      knowledge.dispose();
    }
    _logger.log(LogEvent(LogLevel.info, 'knowledge_installed', context: {
      'repointed': resolution.repointed,
      'orphaned': resolution.orphaned,
      'remapDegraded': resolution.remapDegraded,
    }));
    return Result.success(InstallReport(
      checksum: expected,
      resolution: resolution,
    ));
  }

  /// Lowercase hex SHA-256 of [file], streamed.
  static Future<String> sha256Of(File file) async =>
      (await sha256.bind(file.openRead()).first).toString();

  /// Verify-copy-rename, shared with `PackManager`: checks the SHA-256 of
  /// [candidate], copies it to `<active>.tmp`, re-verifies the copy and
  /// [isUsable], then renames it over [active] (atomic on one volume).
  /// Returns null on success, otherwise the reason (`checksum_mismatch`,
  /// `tmp_mismatch`, `unusable_database`, `io_failure`); on failure the temp
  /// file is removed and [active] is untouched.
  static Future<String?> verifiedSwap({
    required File candidate,
    required String expectedSha256,
    required File active,
    required bool Function(File tmp) isUsable,
  }) async {
    final tmp = File('${active.path}.tmp');
    final expected = expectedSha256.trim().toLowerCase();
    String cleanup(String reason) {
      try {
        if (tmp.existsSync()) tmp.deleteSync();
      } on Object {
        // Best effort; a stale .tmp is overwritten by the next attempt.
      }
      return reason;
    }

    try {
      if (await sha256Of(candidate) != expected) return 'checksum_mismatch';
      await active.parent.create(recursive: true);
      if (tmp.existsSync()) await tmp.delete();
      await candidate.copy(tmp.path);

      // Verify the bytes that will actually be swapped in.
      if (await sha256Of(tmp) != expected) return cleanup('tmp_mismatch');
      if (!isUsable(tmp)) return cleanup('unusable_database');

      // Atomic on the same volume; replaces an existing file.
      await tmp.rename(active.path);
      return null;
    } on Object {
      return cleanup('io_failure');
    }
  }

  static bool _isUsable(File f) {
    sqlite.Database? db;
    try {
      db = sqlite.sqlite3.open(f.path, mode: sqlite.OpenMode.readOnly);
      db.select('SELECT 1 FROM word_sense LIMIT 1');
      return true;
    } on Object {
      return false;
    } finally {
      db?.dispose();
    }
  }

  Result<InstallReport, LkpError> _reject(String reason) {
    _logger.log(LogEvent(LogLevel.warning, 'knowledge_install_rejected',
        context: {'reason': SafeText(reason)}));
    return Result.failure(ValidationError(
        'Dataset release failed verification ($reason); '
        'the previous release remains active.',
        field: 'release'));
  }
}
