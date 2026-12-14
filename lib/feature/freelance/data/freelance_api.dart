import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/http/api_consumer.dart';
import '../../../core/http/either.dart';
import '../../../core/http/failure.dart';
import '../../shared/data/driver_api.dart';
import '../../shared/data/driver_endpoints.dart';
import '../../shared/models/driver_model.dart';
import '../../shared/models/order_model.dart';
import '../../shared/models/paged_result.dart';
import '../../shared/utils/formatters.dart';
import '../models/available_order_model.dart';
import '../models/freelance_document.dart';
import '../models/wallet_model.dart';

/// The requests only the freelance API has (`api/TalabatFreelanceDriver/*`).
/// Auth, profile, availability, location, stats and my orders are shared
/// with the store driver and live in [DriverApi].
class FreelanceApi {
  FreelanceApi(this._api);

  final ApiConsumer _api;

  static const Map<String, dynamic> _publicHeaders = {'Authorization': ''};

  /// `POST register` *(public, multipart)*. Every field and all 7 photos are
  /// required. Returns the driver (status Pending) with its `token`.
  /// 400: duplicate phone / national ID, bad image, wrong code.
  Future<Either<Failure, DriverModel>> register({
    required String phoneNumber,
    required String code,
    required String fullName,
    required String nationalId,
    required String vehicleType,
    required String vehiclePlate,
    required Map<FreelanceDocument, File> photos,
    ProgressCallback? onSendProgress,
  }) async {
    final formData = FormData.fromMap({
      'PhoneNumber': phoneNumber,
      'Code': code,
      'FullName': fullName,
      'NationalId': nationalId,
      'VehicleType': vehicleType,
      'VehiclePlate': vehiclePlate,
      'RememberMe': 'true',
      ...await _files(photos),
    });
    return DriverApi.run(
      _api.postFormData(
        DriverEndpoints.register,
        formData: formData,
        headers: _publicHeaders,
        onSendProgress: onSendProgress,
      ),
      (body) => DriverModel.fromJson(DriverApi.dataMap(body)),
    );
  }

  /// `PUT documents` (multipart): Pending or Rejected only (Approved → 400).
  /// Send only what changed. A Rejected account goes back to Pending.
  /// Returns the updated driver when sent back, and the server message.
  Future<Either<Failure, ({DriverModel? driver, String? message})>>
  updateDocuments({
    String? fullName,
    String? nationalId,
    String? vehicleType,
    String? vehiclePlate,
    Map<FreelanceDocument, File> photos = const {},
    ProgressCallback? onSendProgress,
  }) async {
    final formData = FormData.fromMap({
      'FullName': ?fullName,
      'NationalId': ?nationalId,
      'VehicleType': ?vehicleType,
      'VehiclePlate': ?vehiclePlate,
      ...await _files(photos),
    });
    return DriverApi.run(
      _api.put(
        DriverEndpoints.documents,
        data: formData,
        onSendProgress: onSendProgress,
      ),
      (body) {
        final data = body['data'];
        return (
          driver: (data is Map && data['id'] != null)
              ? DriverModel.fromJson(Map<String, dynamic>.from(data))
              : null,
          message: parseString(body['message']),
        );
      },
    );
  }

  /// `GET orders/available?lat&lng`: open orders whose branch is in range,
  /// nearest first. Also updates the stored location.
  /// 400: not available, or no location.
  Future<Either<Failure, List<AvailableOrderModel>>> getAvailableOrders({
    required double latitude,
    required double longitude,
  }) => DriverApi.run(
    _api.get(
      DriverEndpoints.availableOrders,
      queryParameters: {'lat': latitude, 'lng': longitude},
    ),
    (body) =>
        PagedResult.fromJson(body['data'], AvailableOrderModel.fromJson).items,
  );

  /// `POST orders/{id}/accept`: the first driver to accept gets it.
  /// 409 ([ConflictFailure]): someone else took it. 400: 3 active orders
  /// already, out of range, or not available.
  Future<Either<Failure, OrderModel>> acceptOrder(int orderId) => DriverApi.run(
    _api.post(DriverEndpoints.acceptOrder(orderId)),
    (body) => OrderModel.fromJson(DriverApi.dataMap(body)),
  );

  /// `POST orders/{id}/release`: back out before pickup (Accepted /
  /// Preparing). 400 after pickup. Returns the server message.
  Future<Either<Failure, String?>> releaseOrder(int orderId) => DriverApi.run(
    _api.post(DriverEndpoints.releaseOrder(orderId)),
    (body) => parseString(body['message']),
  );

  /// `GET wallet?page&pageSize`: the balance and its movements, newest first.
  Future<Either<Failure, WalletModel>> getWallet({
    int page = 1,
    int pageSize = 20,
  }) => DriverApi.run(
    _api.get(
      DriverEndpoints.wallet,
      queryParameters: {'page': page, 'pageSize': pageSize},
    ),
    (body) => WalletModel.fromJson(DriverApi.dataMap(body)),
  );

  static Future<Map<String, MultipartFile>> _files(
    Map<FreelanceDocument, File> photos,
  ) async => {
    for (final MapEntry(key: doc, value: file) in photos.entries)
      doc.field: await MultipartFile.fromFile(
        file.path,
        filename: file.path.split(Platform.pathSeparator).last,
      ),
  };
}
