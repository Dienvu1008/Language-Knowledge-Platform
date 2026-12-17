import 'dart:io';

import 'package:test/test.dart';

/// Requirement 16.2: the SDK's public API exposes no Drift type. The entry
/// library may export `lexicon_core` (which has no Drift dependency) in
/// full; every other package export must name what it shows, and none of
/// those names is a database, table, row or companion class.
void main() {
  final source = File('lib/lexicon_sdk.dart').readAsStringSync();
  final exports = [
    for (final m in RegExp(r"export\s+'([^']+)'([^;]*);").allMatches(source))
      (uri: m[1]!, combinators: m[2]!),
  ];

  test('no Drift library is exported', () {
    expect(exports, isNotEmpty);
    for (final e in exports) {
      expect(e.uri, isNot(startsWith('package:drift')), reason: e.uri);
      expect(e.uri, isNot(startsWith('package:sqlite3')), reason: e.uri);
    }
  });

  test('package exports other than lexicon_core list their names', () {
    for (final e in exports) {
      if (!e.uri.startsWith('package:') ||
          e.uri == 'package:lexicon_core/lexicon_core.dart') {
        continue;
      }
      expect(e.combinators.trim(), startsWith('show'), reason: e.uri);
    }
  });

  test('no shown name is a Drift database, table, row or companion', () {
    final drifty = RegExp(r'(Database|Companion|Table|Data)$');
    for (final e in exports) {
      final names = e.combinators
          .replaceFirst(RegExp(r'^\s*show'), '')
          .split(',')
          .map((n) => n.trim())
          .where((n) => n.isNotEmpty);
      for (final n in names) {
        expect(drifty.hasMatch(n), isFalse, reason: '${e.uri} shows $n');
      }
    }
  });

  test('lexicon_core, exported in full, does not depend on Drift', () {
    final pubspec =
        File('../lexicon_core/pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('drift')));
    expect(pubspec, isNot(contains('sqlite3')));
  });
}
