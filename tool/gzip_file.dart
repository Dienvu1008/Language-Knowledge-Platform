// Compresses or decompresses a file with gzip, streaming, using only
// dart:io. Used to package Dataset_Release files for download:
//
//   dart run tool/gzip_file.dart compress <in> <out.gz>
//   dart run tool/gzip_file.dart decompress <in.gz> <out>
//
// Apps decompress with the same dart:io GZipCodec before handing the file to
// KnowledgeDatabaseInstaller, which verifies the manifest checksum.
import 'dart:io';

Future<void> main(List<String> args) async {
  if (args.length != 3 || !{'compress', 'decompress'}.contains(args[0])) {
    stderr.writeln('usage: gzip_file.dart compress|decompress <in> <out>');
    exitCode = 64;
    return;
  }
  final input = File(args[1]);
  if (!input.existsSync()) {
    stderr.writeln('not found: ${input.path}');
    exitCode = 66;
    return;
  }
  final tmp = File('${args[2]}.part');
  final codec = GZipCodec(level: 9);
  final stream = input.openRead();
  final converted = args[0] == 'compress'
      ? stream.transform(codec.encoder)
      : stream.transform(codec.decoder);
  final sink = tmp.openWrite();
  await sink.addStream(converted);
  await sink.close();
  tmp.renameSync(args[2]);
  stdout.writeln('${args[0]}ed ${input.lengthSync()} -> '
      '${File(args[2]).lengthSync()} bytes');
}