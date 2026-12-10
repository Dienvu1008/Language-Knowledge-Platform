import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:lexicon_core/lexicon_core.dart';

import 'model.dart';
import 'pipeline.dart';
import 'record_schema.dart';
import 'text_normalization.dart';

// ---------------------------------------------------------------- Normalize

/// Normalize stage: applies Unicode NFC to every string in every record,
/// including the source record key, so equivalent encodings of the same text
/// yield the same content and the same Stable_Identifier (Requirement 4.5).
List<PipelineRecord> normalizeStage(
        List<PipelineRecord> records, StageContext context) =>
    [
      for (final r in records)
        PipelineRecord(
          entityType: r.entityType,
          sourceRecordKey: nfc(r.sourceRecordKey),
          fields: Map.unmodifiable(
              mapStrings(r.fields, nfc)! as Map<String, Object?>),
          provenance: r.provenance,
        ),
    ];

// ----------------------------------------------------------------- Validate

/// Validate stage: builds each record with the `lexicon_core` constructors.
/// A record that violates a model constraint, duplicates an earlier record's
/// identity, or references a record that is not in the valid set is excluded
/// and reported in [StageContext.validationReport] (Requirement 4.4).
List<PipelineRecord> validateStage(
        List<PipelineRecord> records, StageContext context) =>
    validateBatch(records, context, ValidationState());

/// State that Validate keeps between batches when the pipeline streams a
/// large source in pieces. Only identities of record types that other
/// records reference are kept, so memory grows with lexemes, senses and
/// corpus sentences, not with every record.
final class ValidationState {
  /// Stable_Identifier values of accepted lexemes, word senses and corpus
  /// sentences.
  final Set<String> acceptedReferenceTargets = <String>{};
}

/// Validate one batch. References may point at records accepted in an
/// earlier batch of the same run; duplicate identities across batches are
/// caught by the publisher's primary keys.
List<PipelineRecord> validateBatch(List<PipelineRecord> records,
    StageContext context, ValidationState state) {
  const tiers = [
    {EntityTypes.lexeme},
    {EntityTypes.wordSense},
    {EntityTypes.corpusSentence},
  ];
  final referencedTypes = referenceFields.values.toSet();
  final accepted = state.acceptedReferenceTargets;
  final seen = <StableId>{};
  final ok = List<bool>.filled(records.length, false);

  String? violation(PipelineRecord r) {
    if (!seen.add(recordId(r))) {
      return 'duplicate sourceRecordKey "${r.sourceRecordKey}" for ${r.entityType}';
    }
    if (r.fields[licenseOverrideInvalidField] == true) {
      return '${r.entityType}: license override needs both licenseId and '
          'attributionText';
    }
    try {
      buildEntity(r);
    } on ArgumentError catch (e) {
      final name = e.name;
      return '${r.entityType}${name == null ? '' : '.$name'}: ${e.message}';
    }
    for (final ref in referenceFields.entries) {
      final key = r.fields[ref.key];
      if (key is String &&
          !accepted.contains(referencedId(r, ref.key, key).value)) {
        return '${r.entityType}.${ref.key}: references unknown or excluded '
            '${ref.value} "$key"';
      }
    }
    return null;
  }

  void check(bool Function(PipelineRecord) inTier) {
    for (var i = 0; i < records.length; i++) {
      final r = records[i];
      if (!inTier(r)) continue;
      final problem = violation(r);
      if (problem == null) {
        ok[i] = true;
        if (referencedTypes.contains(r.entityType)) {
          accepted.add(recordId(r).value);
        }
      } else {
        context.validationReport.add(ValidationReportEntry(
            recordId: recordId(r).value, violatedConstraint: problem));
      }
    }
  }

  for (final tier in tiers) {
    check((r) => tier.contains(r.entityType));
  }
  check((r) => !tiers.any((t) => t.contains(r.entityType)));

  return [
    for (var i = 0; i < records.length; i++)
      if (ok[i]) records[i],
  ];
}

// ------------------------------------------------------------------- Enrich

/// Content_Origin and Verification_Status that the Enrich stage assigns to its
/// output records, independent of the values set when the record was imported
/// (Requirement 4.6). Defaults: derived from imported data, still unverified.
final class EnrichmentPolicy {
  const EnrichmentPolicy({
    this.contentOrigin = ContentOrigin.imported,
    this.verificationStatus = VerificationStatus.unverified,
  });

  final ContentOrigin contentOrigin;
  final VerificationStatus verificationStatus;
}

/// Hash of a record's imported content (derived fields excluded), used to
/// detect that a record changed between Dataset_Releases.
String contentFingerprint(PipelineRecord r) {
  Object? canonical(Object? v) => switch (v) {
        final Map<String, Object?> m => {
            for (final k in (m.keys.toList()..sort())) k: canonical(m[k]),
          },
        final List<Object?> l => [for (final e in l) canonical(e)],
        _ => v,
      };
  final content = {
    for (final e in r.fields.entries)
      if (!derivedFields.contains(e.key)) e.key: e.value,
  };
  return sha256
      .convert(utf8.encode(jsonEncode([r.entityType, canonical(content)])))
      .toString();
}

/// What the previous Dataset_Release held for one record.
final class PreviousRecordState {
  const PreviousRecordState({
    required this.contentFingerprint,
    this.updateHistory = const [],
  });

  final String contentFingerprint;
  final List<ProvenanceUpdate> updateHistory;
}

/// Looks up what the previous Dataset_Release held for a record, by
/// Stable_Identifier value. In memory ([PreviousRelease]) or backed by a
/// `release_history.sqlite` file for large releases.
abstract interface class PreviousReleaseLookup {
  PreviousRecordState? lookup(String stableId);
}

/// The previous Dataset_Release, keyed by Stable_Identifier value.
final class PreviousRelease implements PreviousReleaseLookup {
  const PreviousRelease(this.records);

  @override
  PreviousRecordState? lookup(String stableId) => records[stableId];

  /// Builds from the records of an earlier pipeline run (after Enrich).
  factory PreviousRelease.fromRecords(Iterable<PipelineRecord> records) =>
      PreviousRelease({
        for (final r in records)
          recordId(r).value: PreviousRecordState(
            contentFingerprint: contentFingerprint(r),
            updateHistory: r.provenance.updateHistory,
          ),
      });

  final Map<String, PreviousRecordState> records;
}

/// Creates the Enrich stage. It is separate from Import: it derives folded
/// text and Stable_Identifiers, stamps its output with [policy], and, when
/// [previous] is given, carries over each record's update history and appends
/// an entry if the record's content changed (Requirement 2.3).
StageFunction enrichStage({
  EnrichmentPolicy policy = const EnrichmentPolicy(),
  PreviousReleaseLookup? previous,
}) =>
    (records, context) => [
          for (final r in records) _enrich(r, policy, previous),
        ];

PipelineRecord _enrich(PipelineRecord r, EnrichmentPolicy policy,
    PreviousReleaseLookup? previous) {
  final id = recordId(r);
  final fields = Map<String, Object?>.of(r.fields);
  fields['stableId'] = id.value;
  fields['sourceRecordId'] = sourceRecordIdOf(r).value;
  for (final ref in referenceFields.keys) {
    final key = r.fields[ref];
    if (key is String) fields[idFieldFor(ref)] = referencedId(r, ref, key).value;
  }
  final lemma = r.fields['lemma'];
  if (r.entityType == EntityTypes.lexeme && lemma is String) {
    fields['foldedLemma'] = foldDiacritics(lemma);
  }
  final target = r.fields['targetText'];
  if (r.entityType == EntityTypes.translation && target is String) {
    fields['foldedTargetText'] = foldDiacritics(target);
  }

  final p = r.provenance;
  var history = p.updateHistory;
  final before = previous?.lookup(id.value);
  if (before != null) {
    history = before.updateHistory;
    if (before.contentFingerprint != contentFingerprint(r)) {
      history = [
        ...history,
        ProvenanceUpdate(
          datasetVersion: p.datasetVersion,
          changeSummary: 'Record content changed since the previous release.',
          timestamp: p.importTimestamp,
        ),
      ];
    }
  }

  return PipelineRecord(
    entityType: r.entityType,
    sourceRecordKey: r.sourceRecordKey,
    fields: Map.unmodifiable(fields),
    provenance: ProvenanceRecord(
      sourceName: p.sourceName,
      licenseId: p.licenseId,
      attributionText: p.attributionText,
      languageCode: p.languageCode,
      importTimestamp: p.importTimestamp,
      datasetVersion: p.datasetVersion,
      verificationStatus: policy.verificationStatus,
      contentOrigin: policy.contentOrigin,
      updateHistory: history,
    ),
  );
}

/// Normalize, Validate and Enrich wired into [PipelineStages]; Quality Review
/// and Publish keep their defaults until their own tasks replace them.
PipelineStages standardStages({
  EnrichmentPolicy policy = const EnrichmentPolicy(),
  PreviousReleaseLookup? previous,
  StageFunction? publish,
}) =>
    PipelineStages(
      normalize: normalizeStage,
      validate: validateStage,
      enrich: enrichStage(policy: policy, previous: previous),
      publish: publish ?? const PipelineStages().publish,
    );
