import 'dart:async';

import 'package:lexicon_core/lexicon_core.dart';

import 'license_gate.dart';
import 'model.dart';

/// Mutable state shared by stage functions during one run.
final class StageContext {
  StageContext();

  /// Validate-stage findings (Requirement 4.4); later tasks append here.
  final List<ValidationReportEntry> validationReport = [];
}

/// A stage that transforms the record set. Later tasks supply real
/// implementations of Normalize, Validate, Enrich, Quality Review and Publish
/// without touching [ImportPipeline.run] or the stage order.
typedef StageFunction = FutureOr<List<PipelineRecord>> Function(
  List<PipelineRecord> records,
  StageContext context,
);

List<PipelineRecord> _identity(List<PipelineRecord> records, StageContext _) =>
    records;

/// The replaceable stage functions after Import. Defaults pass records through.
final class PipelineStages {
  const PipelineStages({
    this.normalize = _identity,
    this.validate = _identity,
    this.enrich = _identity,
    this.qualityReview = _identity,
    this.publish = _identity,
  });

  final StageFunction normalize;
  final StageFunction validate;
  final StageFunction enrich;
  final StageFunction qualityReview;
  final StageFunction publish;
}

/// Outcome of a pipeline run.
final class PipelineResult {
  const PipelineResult({
    required this.records,
    required this.rejections,
    required this.validationReport,
    required this.stagesRun,
  });

  /// Records that reached the end of Publish.
  final List<PipelineRecord> records;

  /// Sources refused by the license gate; they contributed no records.
  final List<SourceRejection> rejections;
  final List<ValidationReportEntry> validationReport;

  /// Stages executed, in order.
  final List<PipelineStage> stagesRun;
}

/// The Import_Pipeline: Source -> Import -> Normalize -> Validate -> Enrich ->
/// Quality Review -> Publish (Requirement 4.1).
final class ImportPipeline {
  const ImportPipeline({
    required this.licenseManifest,
    this.stages = const PipelineStages(),
  });

  final SourceLicenseManifest licenseManifest;
  final PipelineStages stages;

  /// Runs all stages over [adapters]. [configs] maps adapter source name to its
  /// [SourceConfig]. Adding an adapter only means adding to these arguments.
  Future<PipelineResult> run({
    required List<ImportAdapter> adapters,
    required Map<String, SourceConfig> configs,
  }) async {
    final ran = <PipelineStage>[];
    final context = StageContext();

    // Source: license gate. Rejected sources never reach Import.
    ran.add(PipelineStage.source);
    final rejections = <SourceRejection>[];
    final accepted = <(ImportAdapter, SourceConfig, SourceLicenseEntry)>[];
    for (final adapter in adapters) {
      final decision = checkLicense(licenseManifest, adapter.sourceName);
      if (!decision.isAccepted) {
        rejections.add(decision.rejection!);
        continue;
      }
      final config = configs[adapter.sourceName];
      if (config == null) {
        rejections.add(SourceRejection(
          sourceName: adapter.sourceName,
          reason: 'No SourceConfig supplied.',
        ));
        continue;
      }
      accepted.add((adapter, config, decision.entry!));
    }

    // Import: read through adapters, attach provenance to every record.
    ran.add(PipelineStage.import);
    var records = <PipelineRecord>[];
    for (final (adapter, config, license) in accepted) {
      await for (final raw in adapter.read(config)) {
        records.add(attachProvenance(
          raw: raw,
          sourceName: adapter.sourceName,
          config: config,
          license: license,
        ));
      }
    }

    Future<List<PipelineRecord>> run(
        PipelineStage stage, StageFunction fn) async {
      ran.add(stage);
      return fn(records, context);
    }

    records = await run(PipelineStage.normalize, stages.normalize);
    records = await run(PipelineStage.validate, stages.validate);
    records = await run(PipelineStage.enrich, stages.enrich);
    records = await run(PipelineStage.qualityReview, stages.qualityReview);
    records = await run(PipelineStage.publish, stages.publish);

    return PipelineResult(
      records: List.unmodifiable(records),
      rejections: List.unmodifiable(rejections),
      validationReport: List.unmodifiable(context.validationReport),
      stagesRun: List.unmodifiable(ran),
    );
  }
}

/// Field set on a record whose license override is incomplete; Validate
/// excludes such records (PM-1 Requirement 2.3).
const String licenseOverrideInvalidField = '_licenseOverrideInvalid';

/// Fields that carry an applied license override, so the content fingerprint
/// (and thus update history) sees a change of license or contributor
/// (PM-1 Requirement 2.6).
const String licenseOverrideIdField = '_licenseId';
const String licenseOverrideAttributionField = '_attributionText';

/// Builds the Provenance_Record naming the adapter source and dataset version
/// (Requirement 4.3, 2.2) and wraps [raw] with it. A complete per-record
/// license override replaces the source's license and attribution.
PipelineRecord attachProvenance({
  required RawRecord raw,
  required String sourceName,
  required SourceConfig config,
  required SourceLicenseEntry license,
}) {
  final overrideId = raw.licenseId;
  final overrideText = raw.attributionText;
  final complete = overrideId != null &&
      overrideId.trim().isNotEmpty &&
      overrideText != null &&
      overrideText.trim().isNotEmpty;
  final fields = Map<String, Object?>.of(raw.fields);
  if (complete) {
    fields[licenseOverrideIdField] = overrideId;
    fields[licenseOverrideAttributionField] = overrideText;
  } else if (overrideId != null || overrideText != null) {
    fields[licenseOverrideInvalidField] = true;
  }
  return PipelineRecord(
    entityType: raw.entityType,
    sourceRecordKey: raw.sourceRecordKey,
    fields: Map.unmodifiable(fields),
    provenance: ProvenanceRecord(
      sourceName: sourceName,
      licenseId: complete ? overrideId : license.licenseId!,
      attributionText: complete ? overrideText : license.attributionText!,
      languageCode: raw.languageCode ?? config.languageCode,
      importTimestamp: config.importTimestamp,
      datasetVersion: config.datasetVersion,
      verificationStatus: VerificationStatus.unverified,
      contentOrigin: ContentOrigin.imported,
    ),
  );
}
