import 'package:bayaa_delivery/core/helpers/logger.dart';
import 'package:bayaa_delivery/core/routes/app_router.dart';
import 'package:bayaa_delivery/core/routes/routes.dart';
import 'package:bayaa_delivery/extensions/context_extension.dart';
import 'package:bayaa_delivery/main.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The two separate driver accounts the app supports. Each has its own API
/// (a token of one is refused by the other with 403).
enum AccountType {
  /// مندوب تبع محل: created by a store owner, `api/TalabatDriver/*`.
  store('TalabatDriver'),

  /// دليفري حر: signs up from the app, `api/TalabatFreelanceDriver/*`.
  freelance('TalabatFreelanceDriver');

  const AccountType(this.apiBase);

  /// First path segment of every request of this account type.
  final String apiBase;

  static AccountType fromName(String? name) =>
      name == freelance.name ? freelance : store;
}

/// Owns the **driver** session: the bearer token and the account type it
/// belongs to are kept in `flutter_secure_storage` and cached in memory so the
/// auth interceptor and the endpoints can read them synchronously.
abstract final class SessionManager {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const String _tokenKey = 'talabat_driver_token';
  static const String _accountTypeKey = 'talabat_driver_account_type';

  static String? _token;

  /// Chosen on the entry screen before login, saved with the token. Older
  /// installs have no stored type: they are store drivers.
  static AccountType _accountType = AccountType.store;

  static final List<Future<void> Function()> _logoutListeners = [];

  static bool _handlingUnauthorized = false;

  /// Freelance mode: called instead of logging out when a request made with
  /// the stored token returns 403 (the account isn't Approved, or is
  /// suspended). Set by the freelance feature. Receives the server message
  /// and the request path.
  static void Function(String? message, String path)? onFreelanceForbidden;

  /// Loads the stored token. Call once before `runApp`.
  static Future<void> init() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      _token = (token == null || token.isEmpty) ? null : token;
      _accountType = AccountType.fromName(
        await _storage.read(key: _accountTypeKey),
      );
    } catch (e) {
      // Corrupted keystore (e.g. restored backup): start logged out.
      loggerError('Reading the driver token failed: $e');
      _token = null;
      _accountType = AccountType.store;
      await _storage.deleteAll();
    }
  }

  /// True when a driver token is stored.
  static bool get isLoggedIn => _token != null;

  /// The token to attach to the next request, if any.
  static String? get currentToken => _token;

  /// Every attached token is the stored one (there is no pending token).
  static bool get isUsingStoredToken => _token != null;

  static AccountType get accountType => _accountType;

  static bool get isFreelance => _accountType == AccountType.freelance;

  /// The entry screen choice: decides which API login and every later
  /// request use. Not allowed while logged in (the token belongs to one type).
  static Future<void> selectAccountType(AccountType type) async {
    if (isLoggedIn) return;
    _accountType = type;
    try {
      await _storage.write(key: _accountTypeKey, value: type.name);
    } catch (e) {
      loggerError('Saving the account type failed: $e');
    }
  }

  static Future<void> saveToken(String token) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _accountTypeKey, value: _accountType.name);
  }

  /// Registers a callback that runs on logout (stop location, timers...).
  static void addLogoutListener(Future<void> Function() listener) {
    _logoutListeners.add(listener);
  }

  static Future<void> clearSession() async {
    _token = null;
    try {
      await _storage.delete(key: _tokenKey);
    } catch (e) {
      loggerError('Deleting the driver token failed: $e');
    }
    for (final listener in _logoutListeners) {
      try {
        await listener();
      } catch (e) {
        loggerError('Logout listener failed: $e');
      }
    }
  }

  /// Logs out and goes back to the entry screen.
  ///
  /// Called by the auth interceptor when a request made with the stored token
  /// returns 401 (expired) or 403 (account suspended by the store owner or
  /// admin). [message] is the server's message, shown as is.
  static Future<void> handleUnauthorized({String? message}) async {
    // Late responses of requests sent before the logout must not repeat it.
    if (_handlingUnauthorized || !isLoggedIn) return;
    _handlingUnauthorized = true;
    try {
      await clearSession();
      AppRouter.router.go(Routes.start);
      navigatorKey.currentContext?.showErrorMessage(
        (message != null && message.trim().isNotEmpty)
            ? message
            : 'انتهت الجلسة، من فضلك سجّل الدخول مرة تانية',
      );
    } finally {
      _handlingUnauthorized = false;
    }
  }
}
