import 'package:lexicon_core/lexicon_core.dart';

/// Pipeline stages in their fixed execution order (Requirement 4.1).
enum PipelineStage {
  source,
  import,
  normalize,
  validate,
  enrich,
  qualityReview,
  publish;

  /// The one and only stage order. Adapters never alter it (Requirement 20.4).
  static const List<PipelineStage> ordered = values;
}

/// Configuration of one external source to read (input to [ImportAdapter.read]).
final class SourceConfig {
  const SourceConfig({
    required this.sourceName,
    required this.datasetVersion,
    required this.languageCode,
    required this.importTimestamp,
    this.inputPath,
    this.options = const {},
  });

  /// Must equal the adapter's [ImportAdapter.sourceName].
  final String sourceName;

  /// Version of the upstream dataset (e.g. a dump date).
  final String datasetVersion;

  /// Default Language_Code for records that do not carry their own.
  final LanguageCode languageCode;

  /// Supplied explicitly (not read from the wall clock) so runs are
  /// deterministic (Requirement 4.9).
  final DateTime importTimestamp;

  final String? inputPath;
  final Map<String, Object?> options;
}

/// A source record as an adapter yields it, before provenance is attached.
final class RawRecord {
  const RawRecord({
    required this.entityType,
    required this.sourceRecordKey,
    required this.fields,
    this.languageCode,
    this.licenseId,
    this.attributionText,
  });

  /// Target entity type, e.g. `lexeme`, `wordSense`, `translation`.
  final String entityType;

  /// Key unique within the source; basis for Stable_Identifiers (Requirement 4.9).
  final String sourceRecordKey;

  final Map<String, Object?> fields;

  /// Overrides [SourceConfig.languageCode] when set.
  final LanguageCode? languageCode;

  /// Per-record license override (PM-1). Used instead of the source's
  /// license only together with a non-blank [attributionText]; setting just
  /// one of the two excludes the record at Validate. The source must still
  /// pass the license gate with its own license.
  final String? licenseId;

  /// Per-record attribution override; see [licenseId].
  final String? attributionText;
}

/// Common interface of every Import_Adapter (Requirement 4.2).
abstract interface class ImportAdapter {
  /// Name recorded as the provenance source name; also the key in the
  /// [SourceLicenseManifest].
  String get sourceName;

  Stream<RawRecord> read(SourceConfig config);
}

/// A record inside the pipeline: raw content plus its Provenance_Record
/// (Requirement 4.3, 2.2).
final class PipelineRecord {
  const PipelineRecord({
    required this.entityType,
    required this.sourceRecordKey,
    required this.fields,
    required this.provenance,
  });

  final String entityType;
  final String sourceRecordKey;
  final Map<String, Object?> fields;
  final ProvenanceRecord provenance;

  PipelineRecord copyWith({
    Map<String, Object?>? fields,
    ProvenanceRecord? provenance,
  }) =>
      PipelineRecord(
        entityType: entityType,
        sourceRecordKey: sourceRecordKey,
        fields: fields ?? this.fields,
        provenance: provenance ?? this.provenance,
      );
}

/// One Validate-stage finding (Requirement 4.4).
final class ValidationReportEntry {
  const ValidationReportEntry({
    required this.recordId,
    required this.violatedConstraint,
  });

  final String recordId;
  final String violatedConstraint;
}

/// A source refused by the license gate (Requirement 2.4, 4.13).
final class SourceRejection {
  const SourceRejection({required this.sourceName, required this.reason});

  final String sourceName;
  final String reason;

  @override
  String toString() => 'SourceRejection($sourceName: $reason)';
}
