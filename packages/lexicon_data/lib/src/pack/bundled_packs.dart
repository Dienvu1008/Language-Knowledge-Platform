import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

/// Why a bundled pack is not opened (release-readiness R5).
enum BundledPackIssue {
  /// The file listed in `catalog.json` is not there.
  missing,

  /// Its size or SHA-256 differs from `catalog.json`.
  damaged,

  /// A pack it depends on is missing or damaged.
  dependencyUnavailable,
}

/// A bundled pack that is left out, and why.
final class BundledPackProblem {
  const BundledPackProblem(this.packId, this.file, this.issue,
      {this.dependency});

  final String packId;
  final String file;
  final BundledPackIssue issue;

  /// For [BundledPackIssue.dependencyUnavailable]: the pack it needs.
  final String? dependency;

  @override
  String toString() => 'BundledPackProblem($packId, ${issue.name}'
      '${dependency == null ? '' : ', needs $dependency'})';
}

/// The result of [checkBundledPacks].
final class BundledPackCheck {
  BundledPackCheck(this.usable, this.problems, this.hashedBytes);

  /// Files that match `catalog.json`, with every dependency usable, in
  /// catalog order.
  final List<File> usable;
  final List<BundledPackProblem> problems;

  /// Bytes read to compute SHA-256 values in this check (0 when every pack
  /// was verified before for this app version).
  final int hashedBytes;
}

/// Checks the packs shipped with an app in [directory] against its
/// `catalog.json` before they are opened in place, read-only
/// (release-readiness R5). The SHA-256 of a file is computed once per
/// [appVersion]: verified files are recorded in [stateFile] (a small JSON
/// file in a writable directory of the app), and a later check with the
/// same version only compares sizes. A missing or damaged pack, and every
/// pack that depends on it, is reported in [BundledPackCheck.problems] and
/// left out; the others stay usable. If [stateFile] cannot be written, the
/// next start checks again.
Future<BundledPackCheck> checkBundledPacks({
  required Directory directory,
  required String appVersion,
  required File stateFile,
}) async {
  final catalogFile = File('${directory.path}${Platform.pathSeparator}catalog.json');
  final entries = (jsonDecode(catalogFile.readAsStringSync())
          as Map<String, Object?>)['packs']! as List<Object?>;

  var verified = <String, Object?>{};
  try {
    final state = jsonDecode(stateFile.readAsStringSync());
    if (state is Map && state['appVersion'] == appVersion) {
      verified = (state['verified'] as Map?)?.cast<String, Object?>() ?? {};
    }
  } on Object {
    // No state yet, or unreadable: check every file.
  }

  // Files that need a checksum, hashed in parallel on separate isolates
  // (package:crypto runs on one core, about 60 MB/s on a desktop).
  final toHash = <String>[];
  for (final e in entries.cast<Map<String, Object?>>()) {
    final name = e['file']! as String;
    final file = File('${directory.path}${Platform.pathSeparator}$name');
    final seen = verified[name];
    if (file.existsSync() &&
        file.lengthSync() == e['size'] &&
        !(seen is Map &&
            seen['size'] == e['size'] &&
            seen['sha256'] == e['sha256'])) {
      toHash.add(file.path);
    }
  }
  final digests = await _sha256All(toHash);

  final problems = <BundledPackProblem>[];
  final ok = <String, (File, List<String>)>{};
  final order = <String>[];
  final nowVerified = <String, Object?>{};
  var hashed = 0;
  for (final e in entries.cast<Map<String, Object?>>()) {
    final packId = e['packId']! as String;
    final name = e['file']! as String;
    final size = e['size']! as int;
    final digest = e['sha256']! as String;
    final deps = [for (final d in (e['dependsOn'] as List?) ?? const []) '$d'];
    order.add(packId);
    final file = File('${directory.path}${Platform.pathSeparator}$name');
    if (!file.existsSync()) {
      problems.add(BundledPackProblem(packId, name, BundledPackIssue.missing));
      continue;
    }
    if (file.lengthSync() != size) {
      problems.add(BundledPackProblem(packId, name, BundledPackIssue.damaged));
      continue;
    }
    final computed = digests[file.path];
    if (computed != null) hashed += size;
    final good = computed == null || computed == digest;
    if (!good) {
      problems.add(BundledPackProblem(packId, name, BundledPackIssue.damaged));
      continue;
    }
    nowVerified[name] = {'size': size, 'sha256': digest};
    ok[packId] = (file, deps);
  }

  // Leave out packs whose dependencies are not usable, transitively.
  var changed = true;
  while (changed) {
    changed = false;
    for (final id in ok.keys.toList()) {
      final missingDep =
          ok[id]!.$2.where((d) => !ok.containsKey(d)).firstOrNull;
      if (missingDep != null) {
        problems.add(BundledPackProblem(id, ok[id]!.$1.uri.pathSegments.last,
            BundledPackIssue.dependencyUnavailable,
            dependency: missingDep));
        ok.remove(id);
        changed = true;
      }
    }
  }

  try {
    final tmp = File('${stateFile.path}.tmp');
    stateFile.parent.createSync(recursive: true);
    tmp.writeAsStringSync(jsonEncode({
      'appVersion': appVersion,
      'verified': nowVerified,
    }));
    tmp.renameSync(stateFile.path);
  } on FileSystemException {
    // Not writable: the next start checks again.
  }
  return BundledPackCheck(
      [for (final id in order) if (ok.containsKey(id)) ok[id]!.$1],
      problems,
      hashed);
}

/// SHA-256 of each file in [paths], largest first, on up to 4 isolates.
Future<Map<String, String>> _sha256All(List<String> paths) async {
  final queue = [...paths]
    ..sort((a, b) => File(b).lengthSync().compareTo(File(a).lengthSync()));
  final out = <String, String>{};
  final workers = Platform.numberOfProcessors.clamp(1, 4);
  Future<void> worker() async {
    while (queue.isNotEmpty) {
      final path = queue.removeAt(0);
      out[path] = await Isolate.run(() async =>
          (await sha256.bind(File(path).openRead()).first).toString());
    }
  }

  await Future.wait([for (var i = 0; i < workers; i++) worker()]);
  return out;
}
