import 'package:equatable/equatable.dart';

import '../utils/formatters.dart';

/// Order status as sent by the server:
/// Pending → Accepted → Preparing → ReadyForPickup → OutForDelivery →
/// Delivered, or Rejected / Cancelled. The driver only moves ReadyForPickup →
/// OutForDelivery ("استلمت الطلب") and OutForDelivery → Delivered.
enum OrderStatus {
  pending('Pending', 'في الانتظار'),
  accepted('Accepted', 'اتقبل'),
  preparing('Preparing', 'بيتجهز'),
  readyForPickup('ReadyForPickup', 'جاهز للاستلام'),
  outForDelivery('OutForDelivery', 'خرج للتوصيل'),
  delivered('Delivered', 'تم التوصيل'),
  rejected('Rejected', 'اترفض'),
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
  cashOnDelivery('CashOnDelivery', 'كاش عند الاستلام'),
  wallet('Wallet', 'محفظة (مدفوع)'),

  /// Part from the customer's wallet, the rest cash on delivery.
  walletAndCash('WalletAndCash', 'محفظة + الباقي كاش'),
  unknown('', '-');

  const PaymentMethod(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static PaymentMethod fromApi(dynamic value) {
    final s = value?.toString().toLowerCase().replaceAll('_', '') ?? '';
    if (s == 'cashondelivery' || s == 'cash') return cashOnDelivery;
    if (s == 'wallet') return wallet;
    if (s == 'walletandcash') return walletAndCash;
    return unknown;
  }
}

/// `cashToCollect` from the server; older responses without it fall back to
/// the total for cash on delivery.
double parseCashToCollect(Map<String, dynamic> json, PaymentMethod method) {
  final value = parseDouble(json['cashToCollect']);
  if (value != null) return value < 0 ? 0 : value;
  return method == PaymentMethod.cashOnDelivery
      ? parseDouble(json['total']) ?? 0
      : 0;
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

  /// Paid from the customer's wallet.
  final double walletAmount;

  /// What the driver collects in cash (0 when fully paid).
  final double cashToCollect;
  final String? notes;

  final DateTime? createdAt;
  final DateTime? acceptedAt;
  final DateTime? assignedAt;

  /// The store marked it ReadyForPickup.
  final DateTime? readyAt;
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
    this.walletAmount = 0,
    this.cashToCollect = 0,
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
    this.createdAt,
    this.acceptedAt,
    this.assignedAt,
    this.readyAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.items = const [],
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final paymentMethod = PaymentMethod.fromApi(json['paymentMethod']);
    return OrderModel(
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
      paymentMethod: paymentMethod,
      clientName: parseString(json['clientName']),
      clientPhone: parseString(json['clientPhone']),
      deliveryAddress: parseString(json['deliveryAddress']),
      deliveryLatitude: parseDouble(json['deliveryLatitude']),
      deliveryLongitude: parseDouble(json['deliveryLongitude']),
      distanceKm: parseDouble(json['distanceKm']),
      subTotal: parseDouble(json['subTotal']) ?? 0,
      deliveryFee: parseDouble(json['deliveryFee']) ?? 0,
      total: parseDouble(json['total']) ?? 0,
      walletAmount: parseDouble(json['walletAmount']) ?? 0,
      cashToCollect: parseCashToCollect(json, paymentMethod),
      notes: parseString(json['notes']),
      createdAt: parseApiDate(json['createdAt']),
      acceptedAt: parseApiDate(json['acceptedAt']),
      assignedAt: parseApiDate(json['assignedAt']),
      readyAt: parseApiDate(json['readyAt']),
      pickedUpAt: parseApiDate(json['pickedUpAt']),
      deliveredAt: parseApiDate(json['deliveredAt']),
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => OrderItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  /// The driver has cash to collect from the customer.
  bool get isCash => cashToCollect > 0;

  /// What the driver must collect from the customer (`cashToCollect`).
  double get amountToCollect => cashToCollect;

  String get statusLabel =>
      status == OrderStatus.unknown && rawStatus.isNotEmpty
      ? rawStatus
      : status.label;

  /// `ReadyForPickup` → OutForDelivery ("استلمت الطلب"). The server refuses
  /// pickup before the store marks the order ready.
  bool get canPickUp => status == OrderStatus.readyForPickup;

  /// The store is still preparing it: the driver waits for ReadyForPickup.
  bool get isWaitingForStore =>
      status == OrderStatus.accepted || status == OrderStatus.preparing;

  /// Freelance: "اعتذر عن الطلب" is allowed until pickup.
  bool get canRelease => isWaitingForStore || canPickUp;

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
    walletAmount,
    cashToCollect,
    notes,
    acceptedAt,
    assignedAt,
    readyAt,
    pickedUpAt,
    deliveredAt,
    items,
  ];
}
