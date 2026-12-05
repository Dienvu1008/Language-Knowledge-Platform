import 'errors.dart';

/// Outcome of an operation: a value or a typed [LkpError]. Never throws for
/// expected failures (Requirement 18.10).
sealed class Result<T, E extends LkpError> {
  const Result();

  const factory Result.success(T value) = Success<T, E>;
  const factory Result.failure(E error) = Failure<T, E>;

  bool get isSuccess => this is Success<T, E>;
  bool get isFailure => this is Failure<T, E>;

  /// The value, or null on failure.
  T? get valueOrNull => switch (this) {
        Success<T, E>(:final value) => value,
        Failure<T, E>() => null,
      };

  /// The error, or null on success.
  E? get errorOrNull => switch (this) {
        Success<T, E>() => null,
        Failure<T, E>(:final error) => error,
      };

  R fold<R>(R Function(T value) onSuccess, R Function(E error) onFailure) =>
      switch (this) {
        Success<T, E>(:final value) => onSuccess(value),
        Failure<T, E>(:final error) => onFailure(error),
      };

  Result<U, E> map<U>(U Function(T value) transform) => switch (this) {
        Success<T, E>(:final value) => Success<U, E>(transform(value)),
        Failure<T, E>(:final error) => Failure<U, E>(error),
      };

  Result<U, E> flatMap<U>(Result<U, E> Function(T value) transform) =>
      switch (this) {
        Success<T, E>(:final value) => transform(value),
        Failure<T, E>(:final error) => Failure<U, E>(error),
      };

  T getOrElse(T Function(E error) fallback) => switch (this) {
        Success<T, E>(:final value) => value,
        Failure<T, E>(:final error) => fallback(error),
      };
}

final class Success<T, E extends LkpError> extends Result<T, E> {
  const Success(this.value);
  final T value;

  @override
  bool operator ==(Object other) => other is Success<T, E> && other.value == value;

  @override
  int get hashCode => Object.hash(Success, value);

  @override
  String toString() => 'Success($value)';
}

final class Failure<T, E extends LkpError> extends Result<T, E> {
  const Failure(this.error);
  final E error;

  @override
  bool operator ==(Object other) => other is Failure<T, E> && other.error == error;

  @override
  int get hashCode => Object.hash(Failure, error);

  @override
  String toString() => 'Failure($error)';
}
