// Layering check: verifies package dependency direction for the workspace.
//
// Usage (from repo root): dart run tool/check_layering.dart [packagesDir]
// Exits 0 when the workspace is valid, 1 on any violation, 2 on usage/IO error.
//
// The core logic is the pure function [checkLayering], which takes parsed
// package data and returns violations. It does no IO, so tests can call it
// with generated graphs. Requirements: 16.5, 16.6, 16.7, 16.8, 16.9.

import 'dart:io';

/// Allowed dependency edges from the design's package graph.
const Map<String, Set<String>> defaultAllowedGraph = {
  'lexicon_core': {},
  // lexicon_data implements the ConsentStore interface defined in
  // speech_engine, so this edge is mandated by the design (Requirement 11.5).
  'lexicon_data': {'lexicon_core', 'speech_engine'},
  'lexicon_search': {'lexicon_core', 'lexicon_data'},
  'lexicon_interactive_text': {'lexicon_core', 'lexicon_search'},
  'learning_engine': {'lexicon_core', 'lexicon_data'},
  'speech_engine': {'lexicon_core'},
  'ai_engine': {'lexicon_core'},
  'import_pipeline': {'lexicon_core', 'lexicon_data'},
  'lexicon_sdk': {
    'lexicon_core',
    'lexicon_data',
    'lexicon_search',
    'lexicon_interactive_text',
    'learning_engine',
    'speech_engine',
    'ai_engine',
  },
  'reference_client': {'lexicon_sdk'},
};

/// Packages that are Consuming_Apps (not Platform packages). Platform
/// packages must never depend on these (Requirement 16.7).
const Set<String> defaultConsumingApps = {'reference_client', 'lifeflow'};

/// Packages allowed to depend on Flutter (UI packages, Requirement 16.9).
const Set<String> defaultFlutterAllowed = {'reference_client'};

/// Package name that must have no Platform dependency (Requirement 16.5).
const String defaultRootPackage = 'lexicon_core';

/// Parsed facts about one package, extracted from its pubspec.yaml.
class PackageSpec {
  const PackageSpec({
    required this.name,
    this.dependencies = const {},
    this.dependsOnFlutter = false,
  });

  final String name;

  /// Names in `dependencies` and `dev_dependencies`.
  final Set<String> dependencies;

  /// True if the package depends on the Flutter SDK or a Flutter package.
  final bool dependsOnFlutter;
}

enum ViolationKind {
  disallowedEdge,
  platformDependsOnConsumingApp,
  flutterInNonUiPackage,
  cycle,
  rootHasPlatformDependency,
  unknownPackage,
}

class Violation {
  const Violation(this.kind, this.message);
  final ViolationKind kind;
  final String message;

  @override
  String toString() => '[${kind.name}] $message';
}

/// Pure layering check. Returns every violation found; empty means valid.
///
/// Only edges between packages in [packages] count as Platform edges, plus any
/// edge to a name in [consumingApps]. External pub packages are ignored.
List<Violation> checkLayering(
  List<PackageSpec> packages, {
  Map<String, Set<String>> allowedGraph = defaultAllowedGraph,
  Set<String> consumingApps = defaultConsumingApps,
  Set<String> flutterAllowed = defaultFlutterAllowed,
  String rootPackage = defaultRootPackage,
}) {
  final violations = <Violation>[];
  final names = {for (final p in packages) p.name};
  final byName = {for (final p in packages) p.name: p};

  // Internal edges: targets that are workspace packages or known apps.
  Set<String> internalDeps(PackageSpec p) => p.dependencies
      .where((d) => names.contains(d) || consumingApps.contains(d))
      .toSet();

  for (final p in packages) {
    final isPlatform = !consumingApps.contains(p.name);
    final deps = internalDeps(p);

    if (!allowedGraph.containsKey(p.name)) {
      violations.add(Violation(ViolationKind.unknownPackage,
          '${p.name} is not in the allowed package graph.'));
    }

    final allowed = allowedGraph[p.name] ?? const <String>{};
    for (final d in deps.toList()..sort()) {
      if (isPlatform && consumingApps.contains(d)) {
        violations.add(Violation(ViolationKind.platformDependsOnConsumingApp,
            'Platform package ${p.name} depends on Consuming_App $d.'));
      } else if (p.name == rootPackage) {
        violations.add(Violation(ViolationKind.rootHasPlatformDependency,
            '$rootPackage must not depend on any Platform package, found $d.'));
      } else if (!allowed.contains(d)) {
        violations.add(Violation(ViolationKind.disallowedEdge,
            '${p.name} -> $d is not allowed by the package graph.'));
      }
    }

    if (p.dependsOnFlutter && !flutterAllowed.contains(p.name)) {
      violations.add(Violation(ViolationKind.flutterInNonUiPackage,
          'Non-UI package ${p.name} depends on Flutter.'));
    }
  }

  // Cycle detection over internal edges (iterative-safe DFS, colors).
  final color = <String, int>{}; // 0 unvisited, 1 in stack, 2 done
  final stack = <String>[];
  final reported = <String>{};

  void visit(String n) {
    color[n] = 1;
    stack.add(n);
    final deps = byName[n] == null ? const <String>{} : internalDeps(byName[n]!);
    for (final d in deps.toList()..sort()) {
      if (!byName.containsKey(d)) continue;
      final c = color[d] ?? 0;
      if (c == 1) {
        final cycle = [...stack.sublist(stack.indexOf(d)), d];
        final key = (cycle.sublist(0, cycle.length - 1)..sort()).join(',');
        if (reported.add(key)) {
          violations.add(Violation(
              ViolationKind.cycle, 'Dependency cycle: ${cycle.join(' -> ')}.'));
        }
      } else if (c == 0) {
        visit(d);
      }
    }
    stack.removeLast();
    color[n] = 2;
  }

  for (final n in (names.toList()..sort())) {
    if ((color[n] ?? 0) == 0) visit(n);
  }

  return violations;
}

/// Parses the parts of a pubspec.yaml that the checker needs.
///
/// Handles the block layout that `dart create` produces: top-level
/// sections at column 0, entries indented, `{}` for empty sections. Avoids a
/// YAML dependency so the script runs with the bare Dart SDK.
PackageSpec parsePubspec(String source) {
  String? name;
  String? section;
  String? entry;
  final deps = <String>{};
  var flutter = false;

  for (final raw in source.split(RegExp(r'\r?\n'))) {
    final line = raw.replaceFirst(RegExp(r'\s+#.*$'), '');
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    final indent = line.length - line.trimLeft().length;
    final text = line.trim();
    final colon = text.indexOf(':');
    if (colon < 0) continue;
    final key = text.substring(0, colon).trim();
    final value = text.substring(colon + 1).trim();

    if (indent == 0) {
      section = key;
      entry = null;
      if (key == 'name') name = value;
      continue;
    }
    if (section == 'dependencies' || section == 'dev_dependencies') {
      if (indent <= 2) {
        entry = key;
        deps.add(key);
        if (key == 'flutter' || key.startsWith('flutter_')) flutter = true;
      } else if (key == 'sdk' && value == 'flutter') {
        flutter = true;
        if (entry != null) deps.add(entry);
      }
    }
  }

  if (name == null || name.isEmpty) {
    throw FormatException('pubspec.yaml has no top-level name');
  }
  return PackageSpec(name: name, dependencies: deps, dependsOnFlutter: flutter);
}

/// Reads every `<packagesDir>/*/pubspec.yaml`.
List<PackageSpec> loadPackages(Directory packagesDir) {
  final specs = <PackageSpec>[];
  final dirs = packagesDir.listSync().whereType<Directory>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final dir in dirs) {
    final file = File('${dir.path}${Platform.pathSeparator}pubspec.yaml');
    if (file.existsSync()) specs.add(parsePubspec(file.readAsStringSync()));
  }
  return specs;
}

int run(List<String> args) {
  final dir = Directory(args.isNotEmpty ? args.first : 'packages');
  if (!dir.existsSync()) {
    stderr.writeln('Packages directory not found: ${dir.path}');
    return 2;
  }
  final List<PackageSpec> packages;
  try {
    packages = loadPackages(dir);
  } on FormatException catch (e) {
    stderr.writeln('Could not parse pubspec: ${e.message}');
    return 2;
  }

  final present = {for (final p in packages) p.name};
  final violations = checkLayering(packages);
  for (final missing in defaultAllowedGraph.keys.where((k) => !present.contains(k))) {
    violations.add(Violation(ViolationKind.unknownPackage,
        'Expected package $missing not found under ${dir.path}.'));
  }

  if (violations.isEmpty) {
    stdout.writeln('Layering check passed (${packages.length} packages).');
    return 0;
  }
  stderr.writeln('Layering check FAILED:');
  for (final v in violations) {
    stderr.writeln('  $v');
  }
  return 1;
}

void main(List<String> args) => exit(run(args));
