import 'errors.dart';
import 'language_code.dart';
import 'stable_id.dart';

enum LogLevel { debug, info, warning, error }

/// A stand-in for sensitive text (user notes, recordings, cloud-bound text).
///
/// Holds only a [kind] label and the original length. The raw content is never
/// stored, so it cannot reach a log sink (Requirement 18.11).
final class Redacted {
  const Redacted(this.kind, this.length);

  /// Builds a redacted summary of [raw] without retaining it.
  factory Redacted.of(String raw, {String kind = 'text'}) =>
      Redacted(kind, raw.length);

  final String kind;
  final int length;

  @override
  String toString() => '<redacted:$kind len=$length>';
}

/// A string that the call site asserts is not user content (for example a
/// provider name or a table name). Unwrapped [String] values in a log context
/// are redacted automatically.
final class SafeText {
  const SafeText(this.value);
  final String value;

  @override
  String toString() => value;
}

/// A structured diagnostic event: `{level, code, context}`.
final class LogEvent {
  const LogEvent._(this.level, this.code, this.context);

  /// Builds an event with a sanitized [context].
  ///
  /// Allowed values pass through: null, num, bool, enum, [StableId],
  /// [LanguageCode], [SafeText], [Redacted]. Any [String] is replaced by a
  /// [Redacted] summary. Any other object is replaced by a [Redacted] summary
  /// of its type name, so arbitrary objects cannot leak through `toString`.
  factory LogEvent(LogLevel level, String code,
      {Map<String, Object?> context = const {}}) {
    return LogEvent._(level, code, Map.unmodifiable(sanitizeContext(context)));
  }

  /// Event describing an [LkpError]; includes only its code and message.
  factory LogEvent.fromError(LkpError error,
      {LogLevel level = LogLevel.error,
      Map<String, Object?> context = const {}}) {
    return LogEvent(level, error.code, context: context);
  }

  final LogLevel level;
  final String code;
  final Map<String, Object?> context;

  static Map<String, Object?> sanitizeContext(Map<String, Object?> raw) => {
        for (final e in raw.entries) e.key: _sanitize(e.value),
      };

  static Object? _sanitize(Object? v) => switch (v) {
        null || num() || bool() || Enum() => v,
        StableId() || LanguageCode() || SafeText() || Redacted() => v,
        String() => Redacted.of(v),
        _ => Redacted('object:${v.runtimeType}', 0),
      };

  @override
  String toString() => 'LogEvent($level, $code, $context)';
}

/// Sink for diagnostic events.
///
/// Discipline: call sites that handle user notes, recordings, or cloud-bound
/// text pass a [Redacted] summary, never the raw content. [LogEvent]
/// enforces this for string values; implementations receive sanitized events.
abstract interface class LkpLogger {
  void log(LogEvent event);
}

/// Logger that discards every event.
final class NoopLogger implements LkpLogger {
  const NoopLogger();

  @override
  void log(LogEvent event) {}
}

/// Logger that keeps events in memory, for tests and diagnostics screens.
final class InMemoryLogger implements LkpLogger {
  final List<LogEvent> _events = [];

  List<LogEvent> get events => List.unmodifiable(_events);

  @override
  void log(LogEvent event) => _events.add(event);
}
