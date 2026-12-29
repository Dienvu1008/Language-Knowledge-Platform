// Splits a file into parts of at most <max-bytes> each, or joins the parts
// back, streaming, using only dart:io. Used to publish files that exceed
// GitHub's limit of 2 GiB per release asset (the full Dataset_Release):
//
//   dart run tool/split_file.dart split <file> <max-bytes>
//       writes <file>.part1, <file>.part2, ... next to <file>
//   dart run tool/split_file.dart join <file> <out>
//       joins <file>.part1, <file>.part2, ... (all that exist, in order)
//
// On Windows `copy /b f.part1+f.part2+f.part3 f` and on Linux or macOS
// `cat f.part* > f` give the same result.
import 'dart:io';

Future<void> main(List<String> args) async {
  if (args.length == 3 && args[0] == 'split') {
    final max = int.tryParse(args[2]);
    if (max == null || max < 1) {
      stderr.writeln('max-bytes must be a positive integer');
      exitCode = 64;
      return;
    }
    await _split(File(args[1]), max);
  } else if (args.length == 3 && args[0] == 'join') {
    await _join(File(args[1]), File(args[2]));
  } else {
    stderr.writeln('usage: split_file.dart split <file> <max-bytes>\n'
        '       split_file.dart join <file> <out>');
    exitCode = 64;
  }
}

Future<void> _split(File input, int max) async {
  if (!input.existsSync()) {
    stderr.writeln('not found: ${input.path}');
    exitCode = 66;
    return;
  }
  final total = input.lengthSync();
  final raf = input.openSync();
  try {
    var part = 0;
    var done = 0;
    while (done < total) {
      part++;
      final target = File('${input.path}.part$part');
      final tmp = File('${target.path}.tmp');
      final sink = tmp.openSync(mode: FileMode.write);
      var written = 0;
      while (written < max && done < total) {
        final want = (max - written) < (8 << 20) ? max - written : (8 << 20);
        final chunk = raf.readSync(want);
        if (chunk.isEmpty) break;
        sink.writeFromSync(chunk);
        written += chunk.length;
        done += chunk.length;
      }
      sink.closeSync();
      tmp.renameSync(target.path);
      stdout.writeln('${target.uri.pathSegments.last}: $written bytes');
    }
    stdout.writeln('split $total bytes into $part parts');
  } finally {
    raf.closeSync();
  }
}

Future<void> _join(File first, File output) async {
  final parts = <File>[];
  for (var i = 1;; i++) {
    final f = File('${first.path}.part$i');
    if (!f.existsSync()) break;
    parts.add(f);
  }
  if (parts.isEmpty) {
    stderr.writeln('no parts found for ${first.path}');
    exitCode = 66;
    return;
  }
  final tmp = File('${output.path}.tmp');
  final sink = tmp.openWrite();
  for (final p in parts) {
    await sink.addStream(p.openRead());
  }
  await sink.close();
  tmp.renameSync(output.path);
  stdout.writeln('joined ${parts.length} parts -> ${output.lengthSync()} bytes');
}
