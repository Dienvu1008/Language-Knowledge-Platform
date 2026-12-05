/// Typed failures returned through `Result<T, LkpError>` (Requirement 18.10).
///
/// Every error carries a machine-readable [code] and a human-readable
/// [message]. Messages must never contain raw text sent to a cloud provider or
/// user note content (Requirement 18.11).
sealed class LkpError {
  const LkpError(this.code, this.message);

  /// Stable, machine-readable identifier, e.g. `validation_error`.
  final String code;

  /// Human-readable description without user content.
  final String message;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is LkpError &&
      other.code == code &&
      other.message == message;

  @override
  int get hashCode => Object.hash(runtimeType, code, message);

  @override
  String toString() => '$runtimeType($code: $message)';
}

final class ValidationError extends LkpError {
  const ValidationError(String message, {this.field})
      : super('validation_error', message);

  /// Name of the offending field or constraint, if known.
  final String? field;
}

final class NotFoundError extends LkpError {
  const NotFoundError(String message) : super('not_found', message);
}

final class CapabilityUnavailableError extends LkpError {
  const CapabilityUnavailableError(this.capability, [String? message])
      : super('capability_unavailable',
            message ?? 'Capability "$capability" is not available.');

  final String capability;
}

final class MigrationFailedError extends LkpError {
  const MigrationFailedError(String message)
      : super('migration_failed', message);
}

final class DatabaseOpenError extends LkpError {
  const DatabaseOpenError(String message) : super('database_open_failed', message);
}

final class ImportLicenseError extends LkpError {
  const ImportLicenseError(String message) : super('import_license', message);
}

final class AiSchemaValidationError extends LkpError {
  const AiSchemaValidationError(String message)
      : super('ai_schema_validation', message);
}

final class ConsentRequiredError extends LkpError {
  const ConsentRequiredError(String message)
      : super('consent_required', message);
}

final class ProviderUnavailableError extends LkpError {
  const ProviderUnavailableError(String message)
      : super('provider_unavailable', message);
}
