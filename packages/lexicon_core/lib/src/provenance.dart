import 'language_code.dart';
import 'stable_id.dart';

/// Review state of a record (Requirement 2.2, 2.6).
enum VerificationStatus { unverified, needsReview, humanVerified }

/// How a record came to exist (Requirement 2.2).
///
/// [humanAuthored] is editorial content of a Dataset_Release;
/// [userCreated] is content the user wrote in their own dictionary, stored
/// only on the device (user-dictionary D4).
enum ContentOrigin { imported, humanAuthored, aiGenerated, userCreated }

/// One entry of a record's update history (appended per Dataset_Release).
final class ProvenanceUpdate {
  const ProvenanceUpdate({
    required this.datasetVersion,
    required this.changeSummary,
    required this.timestamp,
  });

  final String datasetVersion;
  final String changeSummary;
  final DateTime timestamp;
}

/// Provenance of a record (Requirement 2.1, 2.2).
///
/// Constructor rule (Requirement 2.6): a record whose [contentOrigin] is
/// [ContentOrigin.aiGenerated] cannot be constructed with
/// [VerificationStatus.humanVerified]. The only path to that state is
/// [markHumanVerified], which models a human reviewer's verification.
final class ProvenanceRecord {
  /// Throws [ArgumentError] if the AI-generated rule or a required-field rule
  /// is violated.
  ProvenanceRecord({
    required this.sourceName,
    required this.licenseId,
    required this.attributionText,
    required this.languageCode,
    required this.importTimestamp,
    required this.datasetVersion,
    required this.verificationStatus,
    required this.contentOrigin,
    List<ProvenanceUpdate> updateHistory = const [],
  }) : updateHistory = List.unmodifiable(updateHistory) {
    if (contentOrigin == ContentOrigin.aiGenerated &&
        verificationStatus == VerificationStatus.humanVerified) {
      throw ArgumentError.value(
        verificationStatus,
        'verificationStatus',
        'AI-generated records cannot be constructed as human-verified.',
      );
    }
    if (sourceName.trim().isEmpty) {
      throw ArgumentError.value(sourceName, 'sourceName', 'must not be empty');
    }
    if (licenseId.trim().isEmpty) {
      throw ArgumentError.value(licenseId, 'licenseId', 'must not be empty');
    }
  }

  /// AI-generated provenance; status is fixed to [VerificationStatus.unverified]
  /// unless [verificationStatus] is another non-human-verified value.
  factory ProvenanceRecord.aiGenerated({
    required String sourceName,
    required String licenseId,
    required String attributionText,
    required LanguageCode languageCode,
    required DateTime importTimestamp,
    required String datasetVersion,
    VerificationStatus verificationStatus = VerificationStatus.unverified,
    List<ProvenanceUpdate> updateHistory = const [],
  }) =>
      ProvenanceRecord(
        sourceName: sourceName,
        licenseId: licenseId,
        attributionText: attributionText,
        languageCode: languageCode,
        importTimestamp: importTimestamp,
        datasetVersion: datasetVersion,
        verificationStatus: verificationStatus,
        contentOrigin: ContentOrigin.aiGenerated,
        updateHistory: updateHistory,
      );

  final String sourceName;
  final String licenseId;
  final String attributionText;
  final LanguageCode languageCode;
  final DateTime importTimestamp;
  final String datasetVersion;
  final VerificationStatus verificationStatus;
  final ContentOrigin contentOrigin;
  final List<ProvenanceUpdate> updateHistory;

  /// Copy marked as verified by a human reviewer.
  ProvenanceRecord markHumanVerified() => ProvenanceRecord._unchecked(
        sourceName: sourceName,
        licenseId: licenseId,
        attributionText: attributionText,
        languageCode: languageCode,
        importTimestamp: importTimestamp,
        datasetVersion: datasetVersion,
        verificationStatus: VerificationStatus.humanVerified,
        contentOrigin: contentOrigin,
        updateHistory: updateHistory,
      );

  /// Copy with [update] appended to the update history (Requirement 2.3).
  ProvenanceRecord withUpdate(ProvenanceUpdate update) =>
      ProvenanceRecord._unchecked(
        sourceName: sourceName,
        licenseId: licenseId,
        attributionText: attributionText,
        languageCode: languageCode,
        importTimestamp: importTimestamp,
        datasetVersion: datasetVersion,
        verificationStatus: verificationStatus,
        contentOrigin: contentOrigin,
        updateHistory: [...updateHistory, update],
      );

  ProvenanceRecord._unchecked({
    required this.sourceName,
    required this.licenseId,
    required this.attributionText,
    required this.languageCode,
    required this.importTimestamp,
    required this.datasetVersion,
    required this.verificationStatus,
    required this.contentOrigin,
    required List<ProvenanceUpdate> updateHistory,
  }) : updateHistory = List.unmodifiable(updateHistory);
}

/// A stored source/provenance row that entities reference by [id]
/// (Requirement 1.1, 2.1).
final class SourceRecord {
  const SourceRecord({required this.id, required this.provenance});

  final StableId id;
  final ProvenanceRecord provenance;
}
