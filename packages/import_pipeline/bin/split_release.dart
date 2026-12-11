import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';

/// Splits a full release into language packs and a catalog
/// (language-packs Requirement 2). See [splitUsage].
Future<void> main(List<String> args) async {
  exitCode = await runSplitCli(args);
}
