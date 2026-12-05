import 'package:lexicon_core/lexicon_core.dart';

/// A recorded consent decision for one cloud provider (Requirement 11.5).
final class ConsentRecord {
  const ConsentRecord({
    required this.providerName,
    required this.granted,
    required this.recordedAt,
  });

  final String providerName;

  /// True for a grant, false for a withdrawal.
  final bool granted;

  /// When the latest grant or withdrawal was recorded.
  final DateTime recordedAt;

  @override
  bool operator ==(Object other) =>
      other is ConsentRecord &&
      other.providerName == providerName &&
      other.granted == granted &&
      other.recordedAt == recordedAt;

  @override
  int get hashCode => Object.hash(providerName, granted, recordedAt);

  @override
  String toString() =>
      'ConsentRecord($providerName, granted: $granted, at: $recordedAt)';
}

/// Persists per-provider cloud consent.
///
/// Defined here and implemented in `lexicon_data` over the User_Database
/// `consent_grants` table (Requirement 11.5). The store keeps the latest
/// decision per provider together with its timestamp. A provider with no
/// record has no consent.
abstract interface class ConsentStore {
  /// True only when the latest decision for [providerName] is a grant.
  Future<bool> hasConsent(String providerName);

  /// Records a grant for [providerName] at [at].
  Future<void> grant(String providerName, DateTime at);

  /// Records a withdrawal for [providerName] at [at].
  Future<void> withdraw(String providerName, DateTime at);

  /// The latest decision for [providerName], or null if none was recorded.
  Future<ConsentRecord?> recordFor(String providerName);
}

/// In-memory [ConsentStore] for tests and apps without a User_Database.
final class InMemoryConsentStore implements ConsentStore {
  final Map<String, ConsentRecord> _records = {};

  @override
  Future<bool> hasConsent(String providerName) async =>
      _records[providerName]?.granted ?? false;

  @override
  Future<void> grant(String providerName, DateTime at) async => _records[
      providerName] = ConsentRecord(
      providerName: providerName, granted: true, recordedAt: at);

  @override
  Future<void> withdraw(String providerName, DateTime at) async =>
      _records[providerName] = ConsentRecord(
          providerName: providerName, granted: false, recordedAt: at);

  @override
  Future<ConsentRecord?> recordFor(String providerName) async =>
      _records[providerName];
}

/// Checks consent before any text or audio leaves the device
/// (Requirements 9.8, 11.4). Returns [ConsentRequiredError] without
/// contacting the provider when consent is missing or withdrawn.
Future<Result<void, LkpError>> requireCloudConsent(
    ConsentStore store, String providerName) async {
  if (await store.hasConsent(providerName)) {
    return const Success(null);
  }
  return Failure(ConsentRequiredError(
      'Cloud provider "$providerName" requires consent; no data was sent.'));
}
