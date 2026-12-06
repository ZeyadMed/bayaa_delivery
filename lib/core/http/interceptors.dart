import 'package:bayaa_delivery/core/helpers/logger.dart';
import 'package:bayaa_delivery/core/local/session_manager.dart';
import 'package:dio/dio.dart';

/// Attaches the Buyer token to every request (read fresh each time, so it is
/// never stale after login/logout) and logs the user out when a request made
/// with the stored token comes back 401.
class AuthInterceptor extends Interceptor {
  const AuthInterceptor();

  static const String _usedStoredTokenKey = 'usedStoredToken';
  static const String _authOptOutKey = 'authOptOut';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // A request may opt out explicitly (e.g. register sends `Authorization: ''`).
    final hasExplicitAuth = options.headers.keys.any(
      (k) => k.toLowerCase() == 'authorization',
    );
    // Remembered so a retried request (same options) keeps opting out.
    final optedOut = options.extra[_authOptOutKey] == true;
    if (!hasExplicitAuth && !optedOut) {
      final token = SessionManager.currentToken;
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
        options.extra[_usedStoredTokenKey] = SessionManager.isUsingStoredToken;
      }
    } else if (hasExplicitAuth &&
        (options.headers['Authorization'] ?? '').toString().isEmpty) {
      options.headers.remove('Authorization');
      options.extra[_authOptOutKey] = true;
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    if (status == 401 &&
        err.requestOptions.extra[_usedStoredTokenKey] == true) {
      SessionManager.handleUnauthorized();
    } else if (status == 403) {
      // Wrong token type for this controller. This is a client bug, not a user error.
      loggerError(
        '403 Forbidden (wrong token type?) on ${err.requestOptions.method} ${err.requestOptions.uri}: ${err.response?.data}',
      );
    }
    handler.next(err);
  }

  /// Whether a 401 for this request is already handled as "session expired".
  static bool isSessionExpiry(DioException err) =>
      err.response?.statusCode == 401 &&
      err.requestOptions.extra[_usedStoredTokenKey] == true;
}

/// Retries a request when the TCP connection could not be opened.
///
/// Only [DioExceptionType.connectionTimeout] and
/// [DioExceptionType.connectionError] are retried. Dio raises both while the
/// connection is still being opened, before any request body is sent, so the
/// server never saw the request and retrying is safe even for POST (no
/// duplicate registrations/orders).
///
/// Must be added LAST to `dio.interceptors` so a failed retry's error isn't
/// handled twice by the interceptors before it.
class RetryOnConnectionFailureInterceptor extends Interceptor {
  RetryOnConnectionFailureInterceptor({
    required this.dio,
    this.retryDelays = const [
      Duration(milliseconds: 500),
      Duration(milliseconds: 1500),
    ],
  });

  final Dio dio;

  /// One entry per retry; its length is the max number of retries.
  final List<Duration> retryDelays;

  static const String _attemptKey = 'connectionRetryAttempt';

  static bool _isRetryable(DioException err) =>
      err.type == DioExceptionType.connectionTimeout ||
      err.type == DioExceptionType.connectionError;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_attemptKey] as int?) ?? 0;

    if (!_isRetryable(err) ||
        attempt >= retryDelays.length ||
        (options.cancelToken?.isCancelled ?? false)) {
      return handler.next(err);
    }

    await Future<void>.delayed(retryDelays[attempt]);
    if (options.cancelToken?.isCancelled ?? false) return handler.next(err);

    options.extra[_attemptKey] = attempt + 1;
    // A FormData instance can only be sent once.
    if (options.data is FormData) {
      options.data = (options.data as FormData).clone();
    }
    logger(
      'Connection failed (${err.type.name}), retry ${attempt + 1}/${retryDelays.length}: ${options.method} ${options.uri}',
    );

    try {
      // Goes through the interceptors again; a further failure is retried by
      // the nested call until the attempts run out.
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
