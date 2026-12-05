import 'model.dart';

/// License and attribution documentation of one source (Requirement 4.10, 4.11).
final class SourceLicenseEntry {
  const SourceLicenseEntry({this.licenseId, this.attributionText});

  final String? licenseId;
  final String? attributionText;
}

/// License documentation keyed by source name.
final class SourceLicenseManifest {
  const SourceLicenseManifest(this.entries);

  final Map<String, SourceLicenseEntry> entries;

  SourceLicenseEntry? operator [](String sourceName) => entries[sourceName];
}

/// Result of the license gate for one source.
final class LicenseDecision {
  const LicenseDecision.accepted(SourceLicenseEntry this.entry)
      : rejection = null;
  const LicenseDecision.rejected(SourceRejection this.rejection) : entry = null;

  final SourceLicenseEntry? entry;
  final SourceRejection? rejection;

  bool get isAccepted => rejection == null;
}

/// Checks [manifest] for [sourceName]; rejects when the entry, its license id,
/// or its attribution text is missing or blank (Requirement 2.4, 4.13, 4.14).
LicenseDecision checkLicense(SourceLicenseManifest manifest, String sourceName) {
  final entry = manifest[sourceName];
  if (entry == null) {
    return LicenseDecision.rejected(SourceRejection(
      sourceName: sourceName,
      reason: 'No SourceLicenseManifest entry (missing license id and attribution).',
    ));
  }
  final missing = <String>[
    if ((entry.licenseId ?? '').trim().isEmpty) 'license id',
    if ((entry.attributionText ?? '').trim().isEmpty) 'attribution text',
  ];
  if (missing.isNotEmpty) {
    return LicenseDecision.rejected(SourceRejection(
      sourceName: sourceName,
      reason: 'Missing ${missing.join(' and ')}.',
    ));
  }
  return LicenseDecision.accepted(entry);
}
