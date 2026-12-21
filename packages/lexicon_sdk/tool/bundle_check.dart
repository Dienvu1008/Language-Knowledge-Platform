// Opens a pack directory the way a shipped app does (release-readiness
// task 3): first start (checksums), second start (sizes only), then a
// search, and prints the times.
//
// Usage: dart run tool/bundle_check.dart <pack dir> <state file>
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('Usage: dart run tool/bundle_check.dart <pack dir> <state file>');
    exitCode = 64;
    return;
  }
  final dir = Directory(args[0]);
  final state = File(args[1]);
  if (state.existsSync()) state.deleteSync();
  for (final start in ['first start', 'second start']) {
    final sw = Stopwatch()..start();
    final sdk = (await LexiconSdkBuilder().openBundledPacks(
            directory: dir,
            appVersion: 'bundle-check',
            verificationState: state))
        .valueOrNull!;
    final opened = sw.elapsedMilliseconds;
    final hits = (await sdk.search('house')).valueOrNull?.length ?? 0;
    stdout.writeln('$start: ${sdk.packs.length} packs open in $opened ms, '
        'problems ${sdk.packProblems}, search "house" $hits hits');
    await sdk.close();
  }
}
