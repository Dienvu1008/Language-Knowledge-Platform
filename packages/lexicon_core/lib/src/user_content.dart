import 'dart:math';

import 'language_code.dart';
import 'provenance.dart';
import 'stable_id.dart';

/// Identifiers and provenance of User_Content, the entries, senses,
/// translations and examples the user writes in their own dictionary
/// (user-dictionary D3, D5).
///
/// Dataset records use UUID v5 values with no prefix, so an identifier with
/// [prefix] is always User_Content and never collides with a dataset id.
abstract final class UserContentIds {
  /// Prefix of every User_Content identifier.
  static const String prefix = 'u-';

  /// Prefix of the source record identifier of a User_Content record.
  static const String sourcePrefix = 'u-src-';

  static final Random _random = Random.secure();

  /// Whether [id] identifies User_Content (or its source record).
  static bool isUserContent(StableId id) => id.value.startsWith(prefix);

  /// A new identifier: [prefix] followed by a random UUID v4.
  static StableId newId() {
    final b = List<int>.generate(16, (_) => _random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40; // version 4
    b[8] = (b[8] & 0x3f) | 0x80; // RFC 4122 variant
    String hex(int from, int to) => [
          for (var i = from; i < to; i++) b[i].toRadixString(16).padLeft(2, '0'),
        ].join();
    return StableId('$prefix${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-'
        '${hex(8, 10)}-${hex(10, 16)}');
  }

  /// The source record identifier of the User_Content record [id].
  static StableId sourceRecordOf(StableId id) =>
      StableId('$sourcePrefix${id.value.substring(prefix.length)}');

  /// The User_Content record a source record identifier from
  /// [sourceRecordOf] belongs to, or null for any other identifier.
  static StableId? recordOfSource(StableId sourceRecordId) =>
      sourceRecordId.value.startsWith(sourcePrefix)
          ? StableId(
              '$prefix${sourceRecordId.value.substring(sourcePrefix.length)}')
          : null;
}

/// Provenance of a User_Content record (user-dictionary D5). There is no
/// stored source record: everything but the language and the creation time
/// is the same for all User_Content.
ProvenanceRecord userContentProvenance({
  required LanguageCode languageCode,
  required DateTime createdAt,
}) =>
    ProvenanceRecord(
      sourceName: userContentSourceName,
      licenseId: userContentLicenseId,
      attributionText: userContentAttribution,
      languageCode: languageCode,
      importTimestamp: createdAt,
      datasetVersion: userContentDatasetVersion,
      verificationStatus: VerificationStatus.unverified,
      contentOrigin: ContentOrigin.userCreated,
    );

/// Source name of User_Content provenance.
const String userContentSourceName = 'User dictionary';

/// License identifier of User_Content provenance (an SPDX `LicenseRef`: the
/// content belongs to the user and is not distributed).
const String userContentLicenseId = 'LicenseRef-User-Content';

/// Attribution text of User_Content provenance.
const String userContentAttribution = 'Added by you';

/// Dataset version of User_Content provenance.
const String userContentDatasetVersion = 'user';
