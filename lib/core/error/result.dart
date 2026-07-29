import 'package:lingua_cards/core/error/failure.dart';

/// Outcome of an operation that is allowed to fail.
///
/// Repositories return this instead of throwing, so a caller cannot forget a
/// failure path: `switch` over a sealed type makes the compiler ask for both
/// branches (`architecture.md` §7).
sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}
