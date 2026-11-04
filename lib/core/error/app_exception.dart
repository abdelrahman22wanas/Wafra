/// Error categories shared by repositories, services and the UI layer.
enum AppErrorType {
  network,
  timeout,
  unauthorized,
  notFound,
  server,
  validation,
  unknown,
}

/// A typed, user-presentable error.
class AppException implements Exception {
  const AppException(this.type, {this.debugMessage});

  final AppErrorType type;
  final String? debugMessage;

  factory AppException.network([String? message]) =>
      AppException(AppErrorType.network, debugMessage: message);
  factory AppException.timeout([String? message]) =>
      AppException(AppErrorType.timeout, debugMessage: message);
  factory AppException.unauthorized([String? message]) =>
      AppException(AppErrorType.unauthorized, debugMessage: message);
  factory AppException.notFound([String? message]) =>
      AppException(AppErrorType.notFound, debugMessage: message);
  factory AppException.server([String? message]) =>
      AppException(AppErrorType.server, debugMessage: message);

  @override
  String toString() =>
      'AppException(${type.name}${debugMessage == null ? '' : ': $debugMessage'})';
}
