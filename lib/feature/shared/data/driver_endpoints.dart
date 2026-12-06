/// Routes of the Talabat driver API, relative to [Endpoints.baseUrl]
/// (which already ends with `api/`).
abstract final class DriverEndpoints {
  static const String _base = 'TalabatDriver';

  // Auth (public)
  static const String sendOtp = '$_base/auth/sendOtp';
  static const String login = '$_base/auth/login';

  // Account
  static const String deviceToken = '$_base/deviceToken';
  static const String profile = '$_base/profile';
  static const String profileImage = '$_base/profile/image';
  static const String availability = '$_base/availability';
  static const String location = '$_base/location';
  static const String stats = '$_base/stats';

  // Orders
  static const String orders = '$_base/orders';
  static String order(int orderId) => '$_base/orders/$orderId';
  static String orderStatus(int orderId) => '$_base/orders/$orderId/status';
}
