abstract class Failure {
  final String message;

  /// HTTP status of the error response, when there was one.
  final int? statusCode;

  Failure(this.message, [this.statusCode]);
}

class AuthFailure extends Failure {
  AuthFailure({required String message}) : super(message);
}

class ValidationFailure extends Failure {
  final List<String> errors;

  ValidationFailure({
    required String message,
    required this.errors,
    int? statusCode,
  }) : super(message, statusCode);
}

class ConnectionFailure extends Failure {
  ConnectionFailure({required String message}) : super(message);
}

class CacheFailure extends Failure {
  CacheFailure({required String message}) : super(message);
}

class RequestTimeOutFailure extends Failure {
  RequestTimeOutFailure({required String message}) : super(message);
}

class SendTimeOutFailure extends Failure {
  SendTimeOutFailure({required String message}) : super(message);
}

class UnknownFailure extends Failure {
  UnknownFailure({required String message}) : super(message);
}

class ServerFailure extends Failure {
  ServerFailure({required String message}) : super(message);
}

class UnauthorizedFailure extends Failure {
  UnauthorizedFailure({required String message}) : super(message);
}

class NetworkFailure extends Failure {
  NetworkFailure({required String message}) : super(message);
}

class PaymentFailure extends Failure {
  PaymentFailure({required String message}) : super(message);
}

class SyncAppFailure extends Failure {
  SyncAppFailure({required String message}) : super(message);
}

class VerifyOTPFailure extends Failure {
  VerifyOTPFailure({required String message}) : super(message);
}

class ParsingFailure extends Failure {
  ParsingFailure({required String message}) : super(message);
}

/// 409: e.g. a freelance driver accepting an order someone else took first.
/// Not shown by ApiConsumer: the caller decides.
class ConflictFailure extends Failure {
  ConflictFailure({required String message}) : super(message, 409);
}

class NotFoundFailure extends Failure {
  NotFoundFailure({required String message}) : super(message);
}
