import 'package:glados/glados.dart';

import '../tool/check_layering.dart';

// Property tests for the pure function checkLayering.
// Requirements: 16.5, 16.6.

const _runs = 120;
final _config = ExploreConfig(numRuns: _runs);

/// Independent cycle oracle (Kahn's algorithm). Self loops count as cycles.
bool _isAcyclic(Map<String, Set<String>> edges) {
  final indegree = {for (final n in edges.keys) n: 0};
  for (final targets in edges.values) {
    for (final t in targets) {
      indegree[t] = indegree[t]! + 1;
    }
  }
  final queue = [
    for (final e in indegree.entries)
      if (e.value == 0) e.key
  ];
  var seen = 0;
  while (queue.isNotEmpty) {
    final n = queue.removeLast();
    seen++;
    for (final t in edges[n]!) {
      indegree[t] = indegree[t]! - 1;
      if (indegree[t] == 0) queue.add(t);
    }
  }
  return seen == edges.length;
}

void main() {
  // Nodes for the free-form graph: lexicon_core is the root.
  const nodes = ['lexicon_core', 'p1', 'p2', 'p3', 'p4', 'p5'];
  final permissive = {for (final n in nodes) n: nodes.toSet()};

  // Feature: language-knowledge-platform, Property 43: Package dependency direction has no cycle
  Glados(any.listWithLengthInRange(36, 37, any.bool), _config).test(
      'Property 43: checker reports no cycle and no path out of lexicon_core exactly when graph is valid',
      (bits) {
    final edges = {for (final n in nodes) n: <String>{}};
    for (var i = 0; i < nodes.length; i++) {
      for (var j = 0; j < nodes.length; j++) {
        if (bits[i * nodes.length + j]) edges[nodes[i]]!.add(nodes[j]);
      }
    }
    final specs = [
      for (final n in nodes) PackageSpec(name: n, dependencies: edges[n]!)
    ];
    final violations = checkLayering(specs,
        allowedGraph: permissive, consumingApps: const {}, flutterAllowed: const {});

    final rootEscapes = edges['lexicon_core']!.isNotEmpty;
    final cyclic = !_isAcyclic(edges);
    final valid = !rootEscapes && !cyclic;

    expect(violations.isEmpty, valid);
    expect(
        violations.any((v) => v.kind == ViolationKind.rootHasPlatformDependency),
        rootEscapes);
    expect(violations.any((v) => v.kind == ViolationKind.cycle), cyclic);
  });

  // Feature: language-knowledge-platform, Property 43: Package dependency direction has no cycle
  Glados(any.listWithLengthInRange(100, 101, any.bool), _config).test(
      'Property 43: random edges over the real package graph are valid exactly when all edges are allowed',
      (bits) {
    final names = defaultAllowedGraph.keys.toList();
    final edges = {for (final n in names) n: <String>{}};
    for (var i = 0; i < names.length; i++) {
      for (var j = 0; j < names.length; j++) {
        if (bits[i * names.length + j]) edges[names[i]]!.add(names[j]);
      }
    }
    final specs = [
      for (final n in names) PackageSpec(name: n, dependencies: edges[n]!)
    ];
    final violations = checkLayering(specs);

    final allAllowed = names.every(
        (n) => edges[n]!.every((d) => defaultAllowedGraph[n]!.contains(d)));
    expect(violations.isEmpty, allAllowed);
    if (allAllowed) expect(_isAcyclic(edges), isTrue);
  });

  // Feature: language-knowledge-platform, Property 43: Package dependency direction has no cycle
  Glados(any.listWithLengthInRange(100, 101, any.bool), _config).test(
      'Property 43: any subset of the allowed graph is valid',
      (bits) {
    final names = defaultAllowedGraph.keys.toList();
    var k = 0;
    final specs = [
      for (final n in names)
        PackageSpec(name: n, dependencies: {
          for (final d in defaultAllowedGraph[n]!.toList()..sort())
            if (bits[k++ % bits.length]) d
        })
    ];
    expect(checkLayering(specs), isEmpty);
  });
}
