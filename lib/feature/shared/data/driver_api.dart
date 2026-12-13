import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/helpers/logger.dart';
import '../../../core/http/api_consumer.dart';
import '../../../core/http/either.dart';
import '../../../core/http/failure.dart';
import '../../auth/models/otp_args.dart';
import '../models/driver_model.dart';
import '../models/driver_stats_model.dart';
import '../models/order_model.dart';
import '../models/paged_result.dart';
import '../utils/formatters.dart';
import 'driver_endpoints.dart';

/// `scope` of `GET orders`.
enum OrdersScope {
  /// Orders with the driver now (default).
  active('active'),

  /// Delivered orders.
  completed('completed'),
  all('all');

  const OrdersScope(this.value);

  final String value;
}

/// The requests both driver APIs share (`api/TalabatDriver/*` or
/// `api/TalabatFreelanceDriver/*`, by [SessionManager.accountType]). The
/// freelance-only ones are in `FreelanceApi`.
///
/// Success envelope: `{ "message": "...", "data": ... }`. Errors are mapped
/// by [ApiConsumer] (4xx messages are shown as is, 401/403 log out).
class DriverApi {
  DriverApi(this._api);

  final ApiConsumer _api;

  /// Public endpoints must not carry a (possibly stale) token.
  static const Map<String, dynamic> _publicHeaders = {'Authorization': ''};

  // ---------------------------------------------------------------- Auth

  /// `POST auth/sendOtp` *(public)*. Store driver: 404 when the number isn't
  /// a driver. Freelance: 400 when it belongs to a store driver. 429: too many
  /// requests.
  Future<Either<Failure, OtpArgs>> sendOtp(String phoneNumber) => _run(
    _api.post(
      DriverEndpoints.sendOtp,
      data: {'phoneNumber': phoneNumber},
      headers: _publicHeaders,
    ),
    (body) {
      final data = _dataMap(body);
      return OtpArgs(
        phoneNumber: phoneNumber,
        expiresInSeconds: parseInt(data['expiresInSeconds'], 300),
        resendAfterSeconds: parseInt(data['resendAfterSeconds'], 60),
        // Only the freelance API sends it.
        isRegistered: data['isRegistered'] != false,
        devCode: parseString(data['devCode']),
      );
    },
  );

  /// `POST auth/login` *(public)*. Returns the driver with its `token`.
  /// 400: wrong or expired code. 401: not registered, or suspended (the
  /// message carries the reason).
  Future<Either<Failure, DriverModel>> login({
    required String phoneNumber,
    required String code,
  }) => _run(
    _api.post(
      DriverEndpoints.login,
      data: {'phoneNumber': phoneNumber, 'code': code, 'rememberMe': true},
      headers: _publicHeaders,
    ),
    (body) => DriverModel.fromJson(_dataMap(body)),
  );

  /// `PUT deviceToken`: after every login and on FCM token refresh.
  Future<Either<Failure, void>> updateDeviceToken(String deviceToken) => _run(
    _api.put(DriverEndpoints.deviceToken, data: {'deviceToken': deviceToken}),
    (_) {},
  );

  // ------------------------------------------------------------- Profile

  Future<Either<Failure, DriverModel>> getProfile() => _run(
    _api.get(DriverEndpoints.profile),
    (body) => DriverModel.fromJson(_dataMap(body)),
  );

  /// `PUT profile/image` (multipart `Image`: jpg, jpeg, png or webp, ≤ 5 MB).
  /// Returns the updated driver when the server sends it back, else null.
  Future<Either<Failure, DriverModel?>> updateProfileImage(File image) async {
    final fileName = image.path.split(Platform.pathSeparator).last;
    final formData = FormData.fromMap({
      'Image': await MultipartFile.fromFile(image.path, filename: fileName),
    });
    return _run(_api.put(DriverEndpoints.profileImage, data: formData), (body) {
      final data = body['data'];
      if (data is Map && data['id'] != null) {
        return DriverModel.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    });
  }

  /// `PATCH availability`. Returns the server message (when turned off it
  /// says how many orders are still with the driver).
  Future<Either<Failure, String?>> setAvailability(bool isAvailable) => _run(
    _api.patch(
      DriverEndpoints.availability,
      data: {'isAvailable': isAvailable},
    ),
    (body) => parseString(body['message']),
  );

  /// `PUT location`: the customer sees it in order tracking.
  Future<Either<Failure, void>> updateLocation({
    required double latitude,
    required double longitude,
  }) => _run(
    _api.put(
      DriverEndpoints.location,
      data: {'latitude': latitude, 'longitude': longitude},
    ),
    (_) {},
  );

  Future<Either<Failure, DriverStatsModel>> getStats() => _run(
    _api.get(DriverEndpoints.stats),
    (body) => DriverStatsModel.fromJson(_dataMap(body)),
  );

  // -------------------------------------------------------------- Orders

  Future<Either<Failure, PagedResult<OrderModel>>> getOrders({
    OrdersScope scope = OrdersScope.active,
    int page = 1,
    int pageSize = 20,
  }) => _run(
    _api.get(
      DriverEndpoints.orders,
      queryParameters: {
        'scope': scope.value,
        'page': page,
        'pageSize': pageSize,
      },
    ),
    (body) => PagedResult.fromJson(body['data'], OrderModel.fromJson),
  );

  /// 404 means the order was reassigned to another driver.
  Future<Either<Failure, OrderModel>> getOrder(int orderId) => _run(
    _api.get(DriverEndpoints.order(orderId)),
    (body) => OrderModel.fromJson(_dataMap(body)),
  );

  /// `PUT orders/{id}/status`: [OrderStatus.outForDelivery] or
  /// [OrderStatus.delivered]. Returns the updated order when sent back.
  Future<Either<Failure, ({OrderModel? order, String? message})>>
  updateOrderStatus(int orderId, OrderStatus status) => _run(
    _api.put(
      DriverEndpoints.orderStatus(orderId),
      data: {'status': status.apiValue},
    ),
    (body) {
      final data = body['data'];
      return (
        order: (data is Map && data['id'] != null)
            ? OrderModel.fromJson(Map<String, dynamic>.from(data))
            : null,
        message: parseString(body['message']),
      );
    },
  );

  // ------------------------------------------------------------- Helpers

  static Map<String, dynamic> dataMap(Map<String, dynamic> body) =>
      _dataMap(body);

  /// Runs [request] and parses its body, mapping parse errors to a failure.
  static Future<Either<Failure, T>> run<T>(
    Future<Either<Failure, Map<String, dynamic>>> request,
    T Function(Map<String, dynamic> body) parse,
  ) => _run(request, parse);

  static Map<String, dynamic> _dataMap(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const FormatException('Missing "data" object');
  }

  static Future<Either<Failure, T>> _run<T>(
    Future<Either<Failure, Map<String, dynamic>>> request,
    T Function(Map<String, dynamic> body) parse,
  ) async {
    final result = await request;
    return result.fold((failure) => Left<Failure, T>(failure), (body) {
      try {
        return Right<Failure, T>(parse(body));
      } catch (e, s) {
        loggerError('DriverApi parsing failed: $e\n$s');
        return Left<Failure, T>(
          ParsingFailure(message: 'حصلت مشكلة في قراية البيانات من السيرفر'),
        );
      }
    });
  }
}
