import 'package:lexicon_core/lexicon_core.dart';

/// Capabilities a Consuming_App can query (Requirements 16.1, 16.3).
enum SdkCapability {
  search,
  lookup,
  tts,
  asr,
  pronunciation,
  learning,
  ai,

  /// The private user dictionary; available when a User_Database is open
  /// (user-dictionary D10).
  userDictionary;

  /// Stable name used in [CapabilityUnavailableError.capability].
  String get label => name;
}

/// Whether a capability can be used right now.
enum CapabilityStatus { available, unavailable }

/// Failure for a capability that has no registered provider. Does not affect
/// other capabilities (Requirement 16.3).
Failure<T, LkpError> unavailable<T>(SdkCapability capability) =>
    Failure<T, LkpError>(CapabilityUnavailableError(capability.label));

/// Runs [body] and converts any thrown exception into a [Result] failure.
/// The message names only the capability and exception type, so it never
/// echoes user text (Requirements 18.10, 18.11).
Future<Result<T, LkpError>> guardResult<T>(LkpLogger logger,
    SdkCapability capability, Future<Result<T, LkpError>> Function() body) async {
  try {
    return await body();
  } catch (e) {
    final error = ProviderUnavailableError(
        'Capability "${capability.label}" failed (${e.runtimeType}).');
    logger.log(LogEvent.fromError(error,
        context: {'capability': SafeText(capability.label)}));
    return Failure<T, LkpError>(error);
  }
}

/// Like [guardResult] for operations that return a plain value.
Future<Result<T, LkpError>> guardValue<T>(LkpLogger logger,
    SdkCapability capability, Future<T> Function() body) =>
    guardResult<T>(logger, capability, () async => Success<T, LkpError>(await body()));
