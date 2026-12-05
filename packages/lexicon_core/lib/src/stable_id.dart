import 'errors.dart';
import 'result.dart';

/// Identifier of a Knowledge_Database record that stays unchanged across
/// Dataset_Releases for the same logical record (Requirement 1.6, 1.7).
///
/// The value is opaque: non-empty, with no whitespace or control characters.
final class StableId implements Comparable<StableId> {
  const StableId._(this.value);

  final String value;

  static final RegExp _valid = RegExp(r'^[^\s\x00-\x1F\x7F]+$');

  /// Validates [raw] and returns a [StableId] or a [ValidationError].
  static Result<StableId, ValidationError> parse(String raw) {
    if (!_valid.hasMatch(raw)) {
      return const Failure(ValidationError(
        'StableId must be non-empty and contain no whitespace or control characters.',
        field: 'stableId',
      ));
    }
    return Success(StableId._(raw));
  }

  /// Like [parse] but throws [ArgumentError]; for trusted internal values.
  factory StableId(String raw) => switch (parse(raw)) {
        Success(:final value) => value,
        Failure(:final error) => throw ArgumentError.value(raw, 'raw', error.message),
      };

  @override
  int compareTo(StableId other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) => other is StableId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
