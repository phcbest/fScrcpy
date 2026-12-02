/// Base exception for ADB protocol and transport failures.
class AdbException implements Exception {
  const AdbException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => cause == null ? message : '$message ($cause)';
}

/// Thrown when the local ADB daemon on 127.0.0.1:5037 cannot be reached.
class AdbServerUnavailableException extends AdbException {
  const AdbServerUnavailableException(super.message, [super.cause]);
}

/// Thrown when ADB returns a FAIL protocol response for a command.
class AdbCommandFailedException extends AdbException {
  const AdbCommandFailedException(super.message, [super.cause]);
}

/// Thrown when an ADB socket operation exceeds its deadline.
class AdbTimeoutException extends AdbException {
  const AdbTimeoutException(super.message, [super.cause]);
}
