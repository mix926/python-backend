/// Sealed-style failure hierarchy used across repositories.
/// Every repository returns `Future<Result<T>>` so the UI never
/// has to deal with raw exceptions.
sealed class Failure {
  const Failure(this.message, {this.code, this.stackTrace});

  final String message;
  final int? code;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType($code): $message';
}

final class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.code, super.stackTrace});
}

final class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.code, super.stackTrace});
}

final class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.code, super.stackTrace});
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code, super.stackTrace});

  /// Convenience to build from a list of field-error messages.
  factory ValidationFailure.fromMessages(List<String> messages) =>
      ValidationFailure(messages.join('\n'));
}

final class CacheFailure extends Failure {
  const CacheFailure(super.message, {super.code, super.stackTrace});
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message, {super.code, super.stackTrace});
}
