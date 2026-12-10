import 'package:mealdraft/core/error/failure.dart';

/// Success or failure as a value, so a caller can't forget the failure case.
sealed class Result<T> {
  const new();
}

final class Ok<T> extends Result<T> {
  const new(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const new(this.failure);

  final Failure failure;
}
