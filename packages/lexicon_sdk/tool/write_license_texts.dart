// Writes the license texts that must accompany the media packs (Noto Emoji,
// Apache 2.0; Unicode CLDR, Unicode License v3) to one text file, for the
// GitHub release of a Dataset_Release:
//
//   dart run tool/write_license_texts.dart <out.txt>
import 'dart:io';

import 'package:lexicon_sdk/licenses.dart';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('usage: write_license_texts.dart <out.txt>');
    exitCode = 64;
    return;
  }
  final b = StringBuffer()
    ..writeln('Third-party license texts for the media packs.')
    ..writeln('The same texts ship with the SDK: package:lexicon_sdk/licenses.dart.');
  for (final t in bundledLicenseTexts) {
    b
      ..writeln()
      ..writeln('=' * 72)
      ..writeln('${t.title} (${t.licenseId}), ${t.sourceName}')
      ..writeln('=' * 72)
      ..writeln()
      ..writeln(t.text.trimRight());
  }
  File(args.single).writeAsStringSync(b.toString());
  stdout.writeln('wrote ${args.single}: ${File(args.single).lengthSync()} bytes');
}
