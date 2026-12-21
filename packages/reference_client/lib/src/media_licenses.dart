import 'package:flutter/foundation.dart';
import 'package:lexicon_sdk/licenses.dart';

/// Adds the license texts the packs need in full (Noto Emoji's Apache 2.0
/// notice, the Unicode License) to Flutter's license page
/// (release-readiness R3). The texts come from the SDK.
void registerMediaLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final t in bundledLicenseTexts) {
      yield LicenseEntryWithLineBreaks([t.title], t.text);
    }
  });
}
