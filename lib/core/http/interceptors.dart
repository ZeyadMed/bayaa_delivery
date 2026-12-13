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
    if (isSessionExpiry(err)) {
      // 401: token missing/expired. 403: the store owner or admin suspended
      // the driver ("حسابك موقوف ..."). Both log out; show the server message.
      if (status == 403) {
        loggerError(
          '403 Forbidden on ${err.requestOptions.method} ${err.requestOptions.uri}: ${err.response?.data}',
        );
        // Freelance: 403 also means "not Approved (yet)". The freelance
        // feature checks the profile and routes by status instead.
        final onForbidden = SessionManager.onFreelanceForbidden;
        if (SessionManager.isFreelance && onForbidden != null) {
          onForbidden(
            serverMessage(err.response?.data),
            err.requestOptions.path,
          );
          return handler.next(err);
        }
      }
      SessionManager.handleUnauthorized(
        message: status == 403 ? serverMessage(err.response?.data) : null,
      );
    }
    handler.next(err);
  }

  /// Whether this error is already handled as "logged out" (401 expired token,
  /// or 403 suspended account) for a request made with the stored token.
  static bool isSessionExpiry(DioException err) {
    final status = err.response?.statusCode;
    return (status == 401 || status == 403) &&
        err.requestOptions.extra[_usedStoredTokenKey] == true;
  }

  /// Reads `message` (or ASP.NET's `Message`) from an error body.
  static String? serverMessage(dynamic data) {
    if (data is Map) {
      final msg = data['message'] ?? data['Message'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString();
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    return null;
  }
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
