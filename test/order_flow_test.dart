import 'package:bayaa_delivery/feature/freelance/models/available_order_model.dart';
import 'package:bayaa_delivery/feature/freelance/models/wallet_model.dart';
import 'package:bayaa_delivery/feature/shared/models/driver_stats_model.dart';
import 'package:bayaa_delivery/feature/shared/models/order_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _order(Map<String, dynamic> extra) => {
  'id': 7,
  'storeName': 'Store',
  'status': 'Preparing',
  'paymentMethod': 'CashOnDelivery',
  'subTotal': 90,
  'deliveryFee': 10,
  'total': 100,
  ...extra,
};

void main() {
  group('OrderStatus', () {
    test('parses ReadyForPickup and Rejected', () {
      expect(OrderStatus.fromApi('ReadyForPickup'), OrderStatus.readyForPickup);
      expect(
        OrderStatus.fromApi('Ready_For_Pickup'),
        OrderStatus.readyForPickup,
      );
      expect(OrderStatus.fromApi('Rejected'), OrderStatus.rejected);
      expect(OrderStatus.readyForPickup.label, 'جاهز للاستلام');
    });

    test('pickup only after ReadyForPickup, release until pickup', () {
      final preparing = OrderModel.fromJson(_order({}));
      expect(preparing.canPickUp, isFalse);
      expect(preparing.isWaitingForStore, isTrue);
      expect(preparing.canRelease, isTrue);

      final ready = OrderModel.fromJson(_order({'status': 'ReadyForPickup'}));
      expect(ready.canPickUp, isTrue);
      expect(ready.canRelease, isTrue);

      final out = OrderModel.fromJson(_order({'status': 'OutForDelivery'}));
      expect(out.canPickUp, isFalse);
      expect(out.canRelease, isFalse);
      expect(out.canDeliver, isTrue);
    });
  });

  group('cashToCollect', () {
    test('wallet + cash collects only the cash part', () {
      final o = OrderModel.fromJson(
        _order({
          'paymentMethod': 'WalletAndCash',
          'walletAmount': 60,
          'cashToCollect': 40,
          'readyAt': '2026-12-14T10:00:00',
        }),
      );
      expect(o.paymentMethod, PaymentMethod.walletAndCash);
      expect(o.walletAmount, 60);
      expect(o.amountToCollect, 40);
      expect(o.isCash, isTrue);
      expect(o.readyAt, isNotNull);
    });

    test('0 means fully paid, nothing to collect', () {
      final o = OrderModel.fromJson(
        _order({'paymentMethod': 'Wallet', 'cashToCollect': 0}),
      );
      expect(o.isCash, isFalse);
      expect(o.amountToCollect, 0);
    });

    test('falls back to the total for cash on delivery without the field', () {
      expect(OrderModel.fromJson(_order({})).amountToCollect, 100);
    });

    test('available orders read cashToCollect too', () {
      final a = AvailableOrderModel.fromJson(
        _order({'paymentMethod': 'WalletAndCash', 'cashToCollect': 25}),
      );
      expect(a.cashToCollect, 25);
      expect(a.isCash, isTrue);
    });
  });

  test('stats parse earnings, balance and rating', () {
    final s = DriverStatsModel.fromJson({
      'balance': -35.5,
      'todayEarnings': 40,
      'monthEarnings': 900,
      'averageRating': 4.6,
      'ratingsCount': 12,
    });
    expect(s.balance, -35.5);
    expect(s.todayEarnings, 40);
    expect(s.monthEarnings, 900);
    expect(s.averageRating, 4.6);
    expect(s.hasRatings, isTrue);
    expect(s.copyWith(isAvailable: true).ratingsCount, 12);
  });

  group('wallet', () {
    test('parses balance and paged transactions', () {
      final w = WalletModel.fromJson({
        'balance': -20,
        'transactions': {
          'items': [
            {
              'id': 1,
              'orderId': 7,
              'type': 'CashCollected',
              'amount': -100,
              'balanceAfter': -20,
              'createdAt': '2026-12-14T10:00:00',
            },
            {'id': 2, 'type': 'Payout', 'amount': -5, 'balanceAfter': 80},
          ],
          'page': 1,
          'pageSize': 20,
          'totalItems': 30,
          'totalPages': 2,
        },
      });
      expect(w.balance, -20);
      expect(w.transactions.items, hasLength(2));
      expect(w.transactions.hasMore, isTrue);
      expect(
        w.transactions.items.first.type,
        WalletTransactionType.cashCollected,
      );
      expect(w.transactions.items.first.orderId, 7);
      expect(w.transactions.items.last.orderId, isNull);
    });

    test('balance label: negative owes, positive is owed', () {
      expect(walletBalanceLabel(-20), startsWith('عليك'));
      expect(walletBalanceLabel(20), startsWith('ليك'));
    });
  });
}
