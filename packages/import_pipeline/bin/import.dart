import 'dart:io';

import 'package:import_pipeline/import_pipeline.dart';

/// Registered adapters by name. Add an entry here to make an adapter
/// selectable from the build config (`"adapter": "<name>"`). The license
/// for each source comes from the `license` block of the build config; for
/// Kaikki use [kaikkiLicenseEntry] (CC-BY-SA-4.0 with attribution).
final Map<String, AdapterFactory> adapters = {
  'kaikki': KaikkiAdapter.fromOptions,
  // Tatoeba sentence pairs (PM-1); use [tatoebaLicenseEntry] as its license.
  'tatoeba': TatoebaAdapter.fromOptions,
  // CC-CEDICT (chinese-language); use [cedictLicenseEntry] as its license.
  'cedict': CedictAdapter.fromOptions,
};

Future<void> main(List<String> args) async {
  exitCode = await runImportCli(args, adapters: adapters);
}
