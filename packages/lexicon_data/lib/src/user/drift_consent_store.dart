import 'package:drift/drift.dart';
import 'package:speech_engine/speech_engine.dart';

import 'user_database.dart';

/// [ConsentStore] over the User_Database `consent_grants` table
/// (Requirement 11.5).
///
/// The table holds one row per provider (`provider_name` is unique), so each
/// grant or withdrawal updates that row with the new decision and timestamp.
class DriftConsentStore implements ConsentStore {
  DriftConsentStore(this._db, {String Function()? idGenerator})
      : _newId = idGenerator ?? _defaultIds();

  final UserDatabase _db;
  final String Function() _newId;

  Future<ConsentGrant?> _row(String providerName) => (_db.select(
          _db.consentGrants)
        ..where((t) => t.providerName.equals(providerName)))
      .getSingleOrNull();

  @override
  Future<bool> hasConsent(String providerName) async =>
      (await _row(providerName))?.granted ?? false;

  @override
  Future<void> grant(String providerName, DateTime at) =>
      _record(providerName, true, at);

  @override
  Future<void> withdraw(String providerName, DateTime at) =>
      _record(providerName, false, at);

  Future<void> _record(String providerName, bool granted, DateTime at) =>
      _db.transaction(() async {
        final existing = await _row(providerName);
        if (existing == null) {
          await _db.into(_db.consentGrants).insert(ConsentGrantsCompanion.insert(
                id: _newId(),
                providerName: providerName,
                granted: granted,
                recordedAt: at,
                lastModified: at,
              ));
        } else {
          await (_db.update(_db.consentGrants)
                ..where((t) => t.providerName.equals(providerName)))
              .write(ConsentGrantsCompanion(
            granted: Value(granted),
            recordedAt: Value(at),
            lastModified: Value(at),
          ));
        }
      });

  @override
  Future<ConsentRecord?> recordFor(String providerName) async {
    final row = await _row(providerName);
    if (row == null) return null;
    return ConsentRecord(
      providerName: row.providerName,
      granted: row.granted,
      recordedAt: row.recordedAt.toUtc(),
    );
  }

  static String Function() _defaultIds() {
    var n = 0;
    final prefix = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return () => 'consent-$prefix-${n++}';
  }
}
