import 'package:bayaa_delivery/core/helpers/logger.dart';
import 'package:bayaa_delivery/core/local/hive_service_impl.dart';
import 'package:bayaa_delivery/core/routes/app_router.dart';
import 'package:bayaa_delivery/core/routes/routes.dart';
import 'package:bayaa_delivery/extensions/context_extension.dart';
import 'package:bayaa_delivery/main.dart';

/// Owns the **Buyer** session: the token used for `api/Buyer/*` requests, the
/// token that is waiting for OTP confirmation, and clearing everything on
/// logout / 401. The Talabat customer has its own, separate `TalabatSession`.
abstract final class SessionManager {
  /// Token returned by `Buyer/login` that is not persisted until the OTP is
  /// verified. Requests made during the OTP step use it.
  static String? _pendingToken;

  static final List<Future<void> Function()> _logoutListeners = [];

  static bool _handlingUnauthorized = false;

  static void setPendingToken(String token) => _pendingToken = token;

  static String? get _storedToken {
    final token = HiveServiceImpl.instance.getAccessToken();
    return (token == null || token.isEmpty) ? null : token;
  }

  /// True when a confirmed (post-OTP) token is stored.
  static bool get isLoggedIn => _storedToken != null;

  /// The token to attach to the next request, if any.
  static String? get currentToken => _pendingToken ?? _storedToken;

  /// Whether [currentToken] is the persisted one (not the pending OTP one).
  static bool get isUsingStoredToken =>
      _pendingToken == null && _storedToken != null;

  /// Persists the pending token after a successful OTP verification.
  static Future<void> commitPendingToken() async {
    final token = _pendingToken;
    if (token == null) return;
    await HiveServiceImpl.instance.saveAccessToken(token);
    _pendingToken = null;
  }

  /// Registers a callback that runs on Buyer logout.
  static void addLogoutListener(Future<void> Function() listener) {
    _logoutListeners.add(listener);
  }

  static Future<void> clearSession() async {
    _pendingToken = null;
    await HiveServiceImpl.instance.clearAccessToken();
    for (final listener in _logoutListeners) {
      try {
        await listener();
      } catch (e) {
        loggerError('Logout listener failed: $e');
      }
    }
  }

  /// Called by the auth interceptor when a request made with the stored token
  /// returns 401 (token expired): log out and go back to the mode selector.
  static Future<void> handleUnauthorized() async {
    if (_handlingUnauthorized) return;
    _handlingUnauthorized = true;
    try {
      await clearSession();
      AppRouter.router.go(Routes.modeSelector);
      navigatorKey.currentContext?.showErrorMessage(
        'انتهت الجلسة، من فضلك سجّل الدخول مرة أخرى',
      );
    } finally {
      _handlingUnauthorized = false;
    }
  }
}
