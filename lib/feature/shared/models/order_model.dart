import 'package:equatable/equatable.dart';

import '../utils/formatters.dart';

/// Order status as sent by the server. Only [pickUp] and [deliver] transitions
/// are allowed for the driver.
enum OrderStatus {
  pending('Pending', 'في الانتظار'),
  accepted('Accepted', 'اتقبل'),
  preparing('Preparing', 'بيتجهز'),
  outForDelivery('OutForDelivery', 'خرج للتوصيل'),
  delivered('Delivered', 'تم التوصيل'),
  cancelled('Cancelled', 'اتلغى'),
  unknown('', 'غير معروف');

  const OrderStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static OrderStatus fromApi(dynamic value) {
    final s = value?.toString().toLowerCase().replaceAll('_', '') ?? '';
    for (final status in values) {
      if (status != unknown && status.apiValue.toLowerCase() == s) {
        return status;
      }
    }
    if (s == 'canceled') return cancelled;
    return unknown;
  }
}

enum PaymentMethod {
  cashOnDelivery('CashOnDelivery'),
  wallet('Wallet'),
  unknown('');

  const PaymentMethod(this.apiValue);

  final String apiValue;

  static PaymentMethod fromApi(dynamic value) {
    final s = value?.toString().toLowerCase() ?? '';
    if (s == 'cashondelivery' || s == 'cash') return cashOnDelivery;
    if (s == 'wallet') return wallet;
    return unknown;
  }
}

class OrderItemModel extends Equatable {
  final String productName;
  final int quantity;
  final String? notes;

  const OrderItemModel({
    required this.productName,
    required this.quantity,
    this.notes,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) => OrderItemModel(
    productName: parseString(json['productName']) ?? '',
    quantity: parseInt(json['quantity'], 1),
    notes: parseString(json['notes']),
  );

  @override
  List<Object?> get props => [productName, quantity, notes];
}

/// `OrderDto`: everything the driver needs to pick up and deliver an order.
class OrderModel extends Equatable {
  final int id;
  final String storeName;
  final String? storeLogoUrl;

  final String? branchName;
  final String? branchAddress;
  final String? branchPhone;
  final double? branchLatitude;
  final double? branchLongitude;

  final OrderStatus status;

  /// Raw status, shown when [status] is [OrderStatus.unknown].
  final String rawStatus;
  final PaymentMethod paymentMethod;

  final String? clientName;
  final String? clientPhone;
  final String? deliveryAddress;
  final double? deliveryLatitude;
  final double? deliveryLongitude;
  final double? distanceKm;

  final double subTotal;
  final double deliveryFee;
  final double total;
  final String? notes;

  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;

  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.storeName,
    required this.status,
    required this.rawStatus,
    required this.paymentMethod,
    required this.subTotal,
    required this.deliveryFee,
    required this.total,
    this.storeLogoUrl,
    this.branchName,
    this.branchAddress,
    this.branchPhone,
    this.branchLatitude,
    this.branchLongitude,
    this.clientName,
    this.clientPhone,
    this.deliveryAddress,
    this.deliveryLatitude,
    this.deliveryLongitude,
    this.distanceKm,
    this.notes,
    this.assignedAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.items = const [],
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
    id: parseInt(json['id']),
    storeName: parseString(json['storeName']) ?? '',
    storeLogoUrl: resolveImageUrl(parseString(json['storeLogoUrl'])),
    branchName: parseString(json['branchName']),
    branchAddress: parseString(json['branchAddress']),
    branchPhone: parseString(json['branchPhone']),
    branchLatitude: parseDouble(json['branchLatitude']),
    branchLongitude: parseDouble(json['branchLongitude']),
    status: OrderStatus.fromApi(json['status']),
    rawStatus: json['status']?.toString() ?? '',
    paymentMethod: PaymentMethod.fromApi(json['paymentMethod']),
    clientName: parseString(json['clientName']),
    clientPhone: parseString(json['clientPhone']),
    deliveryAddress: parseString(json['deliveryAddress']),
    deliveryLatitude: parseDouble(json['deliveryLatitude']),
    deliveryLongitude: parseDouble(json['deliveryLongitude']),
    distanceKm: parseDouble(json['distanceKm']),
    subTotal: parseDouble(json['subTotal']) ?? 0,
    deliveryFee: parseDouble(json['deliveryFee']) ?? 0,
    total: parseDouble(json['total']) ?? 0,
    notes: parseString(json['notes']),
    assignedAt: parseApiDate(json['assignedAt']),
    pickedUpAt: parseApiDate(json['pickedUpAt']),
    deliveredAt: parseApiDate(json['deliveredAt']),
    items: (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => OrderItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );

  bool get isCash => paymentMethod == PaymentMethod.cashOnDelivery;

  /// What the driver must collect from the customer.
  double get amountToCollect => isCash ? total : 0;

  String get statusLabel =>
      status == OrderStatus.unknown && rawStatus.isNotEmpty
      ? rawStatus
      : status.label;

  /// `Accepted` or `Preparing` → OutForDelivery ("استلمت الطلب").
  bool get canPickUp =>
      status == OrderStatus.accepted || status == OrderStatus.preparing;

  /// `OutForDelivery` → Delivered ("تم التوصيل").
  bool get canDeliver => status == OrderStatus.outForDelivery;

  bool get hasBranchLocation =>
      branchLatitude != null && branchLongitude != null;

  bool get hasDeliveryLocation =>
      deliveryLatitude != null && deliveryLongitude != null;

  /// `المعادي` from `15 شارع التحرير - المعادي`: the address without the
  /// details (floor, flat). Falls back to the whole address.
  String get shortAddress {
    final address = deliveryAddress ?? '';
    final parts = address.split(' - ');
    return parts.first.trim().isEmpty ? address : parts.first.trim();
  }

  int get itemsCount => items.fold(0, (sum, i) => sum + i.quantity);

  @override
  List<Object?> get props => [
    id,
    storeName,
    branchName,
    status,
    rawStatus,
    paymentMethod,
    deliveryAddress,
    total,
    notes,
    assignedAt,
    pickedUpAt,
    deliveredAt,
    items,
  ];
}
