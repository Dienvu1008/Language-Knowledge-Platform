// Benchmark smoke run for CI. Runs each benchmark entry point once with
// `--smoke` (tiny dataset, no timing assertions). Entry points are
// `benchmark/bin/*.dart` at the repo root (if present) and
// `packages/*/benchmark/bin/*.dart`; each runs with its package as the
// working directory so package resolution works.
import 'dart:io';

Future<void> main() async {
  final sep = Platform.pathSeparator;
  final roots = <Directory>[Directory('.')];
  final packages = Directory('packages');
  if (packages.existsSync()) {
    roots.addAll(packages.listSync().whereType<Directory>().toList()
      ..sort((a, b) => a.path.compareTo(b.path)));
  }
  var found = 0;
  var failed = false;
  for (final root in roots) {
    final dir = Directory('${root.path}${sep}benchmark${sep}bin');
    if (!dir.existsSync()) continue;
    final entries = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in entries) {
      found++;
      final name = f.uri.pathSegments.last;
      stdout.writeln('Smoke: ${root.path}/benchmark/bin/$name');
      final r = await Process.start(
          Platform.resolvedExecutable, ['run', 'benchmark/bin/$name', '--smoke'],
          workingDirectory: root.path, mode: ProcessStartMode.inheritStdio);
      if (await r.exitCode != 0) failed = true;
    }
  }
  if (found == 0) stdout.writeln('No benchmark entry points found.');
  exit(failed ? 1 : 0);
}
