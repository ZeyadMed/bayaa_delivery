import '../../../core/local/session_manager.dart';

/// Routes of the driver API, relative to [Endpoints.baseUrl] (which already
/// ends with `api/`).
///
/// The base follows the account type chosen on the entry screen:
/// `TalabatDriver` (store driver) or `TalabatFreelanceDriver` (freelance).
/// The shared routes below exist on both.
abstract final class DriverEndpoints {
  static String get _base => SessionManager.accountType.apiBase;

  // Auth (public)
  static String get sendOtp => '$_base/auth/sendOtp';
  static String get login => '$_base/auth/login';

  // Account
  static String get deviceToken => '$_base/deviceToken';
  static String get profile => '$_base/profile';

  /// Store driver only.
  static String get profileImage => '$_base/profile/image';
  static String get availability => '$_base/availability';
  static String get location => '$_base/location';
  static String get stats => '$_base/stats';

  // Orders
  static String get orders => '$_base/orders';
  static String order(int orderId) => '$_base/orders/$orderId';
  static String orderStatus(int orderId) => '$_base/orders/$orderId/status';

  // Freelance only
  static const String _freelance = 'TalabatFreelanceDriver';
  static const String register = '$_freelance/register';
  static const String documents = '$_freelance/documents';
  static const String availableOrders = '$_freelance/orders/available';
  static const String wallet = '$_freelance/wallet';
  static String acceptOrder(int orderId) =>
      '$_freelance/orders/$orderId/accept';
  static String releaseOrder(int orderId) =>
      '$_freelance/orders/$orderId/release';
}
