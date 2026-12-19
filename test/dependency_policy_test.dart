import 'dart:io';

import 'package:test/test.dart';

/// Dependency rules that the layering check does not cover:
/// 20.8 no backend or network client dependency in any package, 17.1 the
/// Reference_Client reaches the platform only through the SDK, 12.12 the
/// Learning_Engine never references the Knowledge_Database schema.
///
/// Reads the `dependencies` section of each pubspec (dev dependencies do
/// not ship). Run from the repository root.

/// Packages that would let a package call a server.
const _backend = {
  'http', 'dio', 'chopper', 'retrofit', 'graphql', 'graphql_flutter',
  'grpc', 'web_socket_channel', 'socket_io_client', 'firebase_core',
  'cloud_firestore', 'firebase_database', 'supabase', 'supabase_flutter',
  'appwrite', 'amplify_flutter', 'parse_server_sdk',
};

/// Direct dependency names in the `dependencies:` block of [pubspec].
Set<String> _dependencies(String pubspec) {
  final out = <String>{};
  var inBlock = false;
  for (final line in pubspec.split(RegExp(r'\r?\n'))) {
    if (RegExp(r'^\S').hasMatch(line)) {
      inBlock = line.trimRight() == 'dependencies:';
      continue;
    }
    if (!inBlock) continue;
    final m = RegExp(r'^  ([a-z0-9_]+):').firstMatch(line);
    if (m != null) out.add(m[1]!);
  }
  return out;
}

void main() {
  final packages = [
    for (final d in Directory('packages').listSync())
      if (d is Directory && File('${d.path}/pubspec.yaml').existsSync()) d,
  ];

  test('the pubspec reader sees the dependencies block only', () {
    expect(
        _dependencies('name: x\ndependencies:\n  a: ^1.0.0\n  b:\n    path: ../b\n'
            'dev_dependencies:\n  c: ^1.0.0\n'),
        {'a', 'b'});
  });

  test('20.8: no package depends on a backend or network client', () {
    expect(packages, hasLength(greaterThanOrEqualTo(10)));
    for (final p in packages) {
      final deps = _dependencies(File('${p.path}/pubspec.yaml').readAsStringSync());
      expect(deps.intersection(_backend), isEmpty, reason: p.path);
    }
  });

  test('17.1: the Reference_Client depends on the SDK, Flutter, TTS, an '
      'audio player and an SVG renderer only',
      () {
    final deps = _dependencies(
        File('packages/reference_client/pubspec.yaml').readAsStringSync());
    // audioplayers plays the recordings of audio packs (pm-2-audio D10);
    // flutter_svg draws the pictures of media packs (media design M8).
    const allowed = {
      'flutter',
      'lexicon_sdk',
      'flutter_tts',
      'audioplayers',
      'flutter_svg',
    };
    expect(deps, allowed);
    for (final f in Directory('packages/reference_client/lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      for (final m in RegExp(r"import\s+'package:([a-z0-9_]+)/")
          .allMatches(f.readAsStringSync())) {
        expect({...allowed, 'reference_client'}, contains(m[1]),
            reason: f.path);
      }
    }
  });

  test('12.12: the Learning_Engine never names the Knowledge_Database', () {
    for (final f in Directory('packages/learning_engine/lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final text = f.readAsStringSync();
      expect(text, isNot(contains('KnowledgeDatabase')), reason: f.path);
      expect(text, isNot(contains('knowledge_database')), reason: f.path);
    }
  });
}
