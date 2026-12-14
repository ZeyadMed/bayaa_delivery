import 'package:equatable/equatable.dart';

import '../../shared/models/paged_result.dart';
import '../../shared/utils/formatters.dart';

/// Freelance wallet movement type.
enum WalletTransactionType {
  /// + delivery fee minus the platform commission.
  deliveryEarning('DeliveryEarning', 'ربح توصيل'),

  /// − the cash the driver collected from the customer.
  cashCollected('CashCollected', 'كاش حصّلته'),

  /// + cash the driver handed to the platform.
  cashReceived('CashReceived', 'سلّمت كاش للمنصة'),

  /// − the platform paid the driver.
  payout('Payout', 'المنصة دفعتلك'),

  /// ± manual change by the admin.
  adjustment('Adjustment', 'تعديل'),
  unknown('', 'حركة');

  const WalletTransactionType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static WalletTransactionType fromApi(dynamic value) {
    final s = value?.toString().toLowerCase() ?? '';
    for (final t in values) {
      if (t != unknown && t.apiValue.toLowerCase() == s) return t;
    }
    return unknown;
  }
}

class WalletTransactionModel extends Equatable {
  final int id;
  final int? orderId;
  final WalletTransactionType type;
  final String rawType;

  /// Signed: positive adds to the balance, negative takes from it.
  final double amount;
  final double balanceAfter;
  final String? note;
  final DateTime? createdAt;

  const WalletTransactionModel({
    required this.id,
    required this.type,
    required this.rawType,
    required this.amount,
    required this.balanceAfter,
    this.orderId,
    this.note,
    this.createdAt,
  });

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    final orderId = parseInt(json['orderId'], -1);
    return WalletTransactionModel(
      id: parseInt(json['id']),
      orderId: orderId > 0 ? orderId : null,
      type: WalletTransactionType.fromApi(json['type']),
      rawType: json['type']?.toString() ?? '',
      amount: parseDouble(json['amount']) ?? 0,
      balanceAfter: parseDouble(json['balanceAfter']) ?? 0,
      note: parseString(json['note']),
      createdAt: parseApiDate(json['createdAt']),
    );
  }

  String get label =>
      type == WalletTransactionType.unknown && rawType.isNotEmpty
      ? rawType
      : type.label;

  @override
  List<Object?> get props => [id, type, amount, balanceAfter, note, createdAt];
}

/// `GET wallet?page&pageSize`: `{ balance, transactions }`. `transactions`
/// is paged (`{ items, page, ... }`); a bare list is tolerated too.
class WalletModel {
  final double balance;
  final PagedResult<WalletTransactionModel> transactions;

  const WalletModel({required this.balance, required this.transactions});

  factory WalletModel.fromJson(Map<String, dynamic> json) => WalletModel(
    balance: parseDouble(json['balance']) ?? 0,
    transactions: PagedResult.fromJson(
      json['transactions'] ?? const <dynamic>[],
      WalletTransactionModel.fromJson,
    ),
  );
}

/// "عليك 50.00 ج.م للمنصة" / "ليك 50.00 ج.م عند المنصة" / "حسابك مقفول".
String walletBalanceLabel(double balance) {
  if (balance < 0) return 'عليك ${formatMoney(-balance)} للمنصة';
  if (balance > 0) return 'ليك ${formatMoney(balance)} عند المنصة';
  return 'مفيش فلوس عليك أو ليك';
}
