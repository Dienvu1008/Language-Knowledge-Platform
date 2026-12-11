import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../user/user_database.dart';

/// Outcome counts of an [OrphanResolver.resolve] run.
final class OrphanResolution {
  const OrphanResolution({
    required this.unchanged,
    required this.repointed,
    required this.orphaned,
    required this.remapDegraded,
  });

  /// Saved items whose identifier exists in the new Knowledge_Database.
  final int unchanged;

  /// Saved items re-pointed to a replacement identifier via `id_remap`.
  final int repointed;

  /// Saved items flagged orphaned (snapshot kept).
  final int orphaned;

  /// True when the supplied remap was malformed or unreadable and every
  /// unresolved identifier was orphaned instead.
  final bool remapDegraded;

  @override
  String toString() => 'OrphanResolution(unchanged: $unchanged, '
      'repointed: $repointed, orphaned: $orphaned, '
      'remapDegraded: $remapDegraded)';
}

/// After a Knowledge_Database swap, re-points or orphans User_Database
/// references (Requirements 3.8, 3.9, 3.10).
///
/// References are plain Stable_Identifier strings; this class looks them up in
/// the new Knowledge_Database through a separate connection and never relies
/// on cross-database foreign keys (Requirement 3.7). Flashcards reference
/// saved items by local id, so they follow their saved item automatically.
/// A malformed remap never throws: it degrades to orphaning, which keeps all
/// data.
final class OrphanResolver {
  const OrphanResolver();

  /// Resolves every saved item against [knowledge].
  ///
  /// The remap comes from [remapJson] (the `id_remap.json` of a release, a JSON
  /// object of old id to new id) when given, otherwise from the `id_remap`
  /// table of [knowledge].
  Future<OrphanResolution> resolve(
    UserDatabase user,
    sqlite.Database knowledge, {
    String? remapJson,
  }) =>
      resolveAcross(user, [knowledge], remapJson: remapJson);

  /// Resolves every saved item against a Pack_Set (language-packs
  /// Requirement 5.4): an identifier exists when any of [packs] has it. The
  /// remap comes from [remapJson] when given, otherwise from the `id_remap`
  /// tables of all [packs]. With no packs every saved item is orphaned, and
  /// none is deleted.
  Future<OrphanResolution> resolveAcross(
    UserDatabase user,
    List<sqlite.Database> packs, {
    String? remapJson,
  }) async {
    var degraded = false;
    Map<String, String> remap;
    try {
      remap = remapJson != null
          ? _parseJson(remapJson)
          : {for (final k in packs) ..._readTable(k)};
    } on Object {
      remap = const {};
      degraded = true;
    }
    bool exists(String id) => packs.any((k) => _exists(k, id));

    var unchanged = 0, repointed = 0, orphaned = 0;
    await user.transaction(() async {
      final rows = await user
          .customSelect(
              'SELECT id, word_sense_stable_id, is_orphaned '
              'FROM saved_vocabulary_items',
              readsFrom: {})
          .get();
      for (final row in rows) {
        final id = row.read<String>('id');
        final oldId = row.read<String>('word_sense_stable_id');
        final wasOrphaned = row.read<int>('is_orphaned') != 0;

        if (exists(oldId)) {
          unchanged++;
          if (wasOrphaned) await _setOrphaned(user, id, false);
          continue;
        }
        final newId = remap[oldId];
        if (newId != null &&
            newId != oldId &&
            exists(newId) &&
            !await _savedItemHas(user, newId)) {
          await user.customUpdate(
            'UPDATE saved_vocabulary_items SET word_sense_stable_id = ?, '
            'is_orphaned = 0, last_modified = $_now WHERE id = ?',
            variables: [Variable<String>(newId), Variable<String>(id)],
            updates: {},
          );
          await user.customUpdate(
            'UPDATE lookup_history_entries SET word_sense_stable_id = ?, '
            'last_modified = $_now WHERE word_sense_stable_id = ?',
            variables: [Variable<String>(newId), Variable<String>(oldId)],
            updates: {},
          );
          repointed++;
        } else {
          orphaned++;
          if (!wasOrphaned) await _setOrphaned(user, id, true);
        }
      }
    });
    return OrphanResolution(
      unchanged: unchanged,
      repointed: repointed,
      orphaned: orphaned,
      remapDegraded: degraded,
    );
  }

  static const _now = "CAST(strftime('%s', 'now') AS INTEGER)";

  static Future<void> _setOrphaned(UserDatabase u, String id, bool v) =>
      u.customUpdate(
        'UPDATE saved_vocabulary_items SET is_orphaned = ?, '
        'last_modified = $_now WHERE id = ?',
        variables: [Variable<int>(v ? 1 : 0), Variable<String>(id)],
        updates: {},
      );

  static Future<bool> _savedItemHas(UserDatabase u, String stableId) async {
    final r = await u.customSelect(
      'SELECT 1 FROM saved_vocabulary_items WHERE word_sense_stable_id = ?',
      variables: [Variable<String>(stableId)],
      readsFrom: {},
    ).get();
    return r.isNotEmpty;
  }

  static bool _exists(sqlite.Database k, String id) =>
      k.select('SELECT 1 FROM word_sense WHERE stable_id = ?', [id]).isNotEmpty;

  static Map<String, String> _readTable(sqlite.Database k) {
    final rows = k.select('SELECT old_stable_id, new_stable_id FROM id_remap');
    return {
      for (final r in rows)
        if (r['old_stable_id'] is String &&
            r['new_stable_id'] is String &&
            (r['new_stable_id'] as String).isNotEmpty)
          r['old_stable_id'] as String: r['new_stable_id'] as String,
    };
  }

  /// Throws [FormatException] unless [json] is an object of string to string.
  static Map<String, String> _parseJson(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map) {
      throw const FormatException('id_remap must be a JSON object');
    }
    final out = <String, String>{};
    for (final e in decoded.entries) {
      final v = e.value;
      if (e.key is! String || v is! String || v.isEmpty) {
        throw const FormatException('id_remap entries must be strings');
      }
      out[e.key as String] = v;
    }
    return out;
  }
}
