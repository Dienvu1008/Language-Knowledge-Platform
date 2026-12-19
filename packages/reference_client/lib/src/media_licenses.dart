import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the licenses of the media packs' sources to Flutter's license page
/// (media Requirement 1.3, design M8): the emoji artwork (Noto Emoji) and
/// the emoji names (Unicode CLDR). The texts ship as assets.
void registerMediaLicenses({AssetBundle? bundle}) {
  final b = bundle ?? rootBundle;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Noto Emoji (media packs)'],
        await b.loadString('assets/licenses/noto-emoji.txt'));
    yield LicenseEntryWithLineBreaks(['Unicode CLDR (emoji names)'],
        await b.loadString('assets/licenses/unicode-cldr.txt'));
  });
}
