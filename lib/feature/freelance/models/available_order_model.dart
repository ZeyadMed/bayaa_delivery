import 'package:equatable/equatable.dart';

import '../../shared/models/order_model.dart';
import '../../shared/utils/formatters.dart';

/// An open order a freelance driver can accept (`GET orders/available`).
/// No customer name or phone: they come with the full order after accepting.
class AvailableOrderModel extends Equatable {
  final int id;
  final String storeName;
  final String? storeLogoUrl;
  final String? branchName;
  final String? branchAddress;
  final double? branchLatitude;
  final double? branchLongitude;
  final String? deliveryAddress;
  final double? deliveryLatitude;
  final double? deliveryLongitude;

  /// Branch → customer.
  final double? distanceKm;

  /// Me → branch.
  final double? pickupDistanceKm;
  final OrderStatus status;
  final PaymentMethod paymentMethod;
  final double deliveryFee;
  final double total;
  final int itemsCount;
  final DateTime? createdAt;

  const AvailableOrderModel({
    required this.id,
    required this.storeName,
    required this.status,
    required this.paymentMethod,
    required this.deliveryFee,
    required this.total,
    this.storeLogoUrl,
    this.branchName,
    this.branchAddress,
    this.branchLatitude,
    this.branchLongitude,
    this.deliveryAddress,
    this.deliveryLatitude,
    this.deliveryLongitude,
    this.distanceKm,
    this.pickupDistanceKm,
    this.itemsCount = 0,
    this.createdAt,
  });

  factory AvailableOrderModel.fromJson(Map<String, dynamic> json) =>
      AvailableOrderModel(
        id: parseInt(json['id']),
        storeName: parseString(json['storeName']) ?? '',
        storeLogoUrl: resolveImageUrl(parseString(json['storeLogoUrl'])),
        branchName: parseString(json['branchName']),
        branchAddress: parseString(json['branchAddress']),
        branchLatitude: parseDouble(json['branchLatitude']),
        branchLongitude: parseDouble(json['branchLongitude']),
        deliveryAddress: parseString(json['deliveryAddress']),
        deliveryLatitude: parseDouble(json['deliveryLatitude']),
        deliveryLongitude: parseDouble(json['deliveryLongitude']),
        distanceKm: parseDouble(json['distanceKm']),
        pickupDistanceKm: parseDouble(json['pickupDistanceKm']),
        status: OrderStatus.fromApi(json['status']),
        paymentMethod: PaymentMethod.fromApi(json['paymentMethod']),
        deliveryFee: parseDouble(json['deliveryFee']) ?? 0,
        total: parseDouble(json['total']) ?? 0,
        itemsCount: parseInt(json['itemsCount']),
        createdAt: parseApiDate(json['createdAt']),
      );

  bool get isCash => paymentMethod == PaymentMethod.cashOnDelivery;

  bool get hasBranchLocation =>
      branchLatitude != null && branchLongitude != null;

  /// `المعادي` from `15 شارع التحرير - المعادي`.
  String get shortAddress {
    final address = deliveryAddress ?? '';
    final parts = address.split(' - ');
    return parts.first.trim().isEmpty ? address : parts.first.trim();
  }

  @override
  List<Object?> get props => [
    id,
    storeName,
    branchName,
    status,
    paymentMethod,
    deliveryAddress,
    distanceKm,
    pickupDistanceKm,
    deliveryFee,
    total,
    itemsCount,
  ];
}
