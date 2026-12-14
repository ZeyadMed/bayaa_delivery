import 'dart:async';

/// App-wide events, so screens that don't share a widget tree (home list,
/// order details, push handler) stay in sync.
sealed class DriverEvent {
  const DriverEvent();
}

/// Something changed: reload active orders and stats.
class OrdersChanged extends DriverEvent {
  const OrdersChanged();
}

/// Push "طلب جديد": an order was assigned to the driver.
class NewOrderAssigned extends DriverEvent {
  final int? orderId;
  final String? title;
  final String? body;

  const NewOrderAssigned({this.orderId, this.title, this.body});
}

/// Push "الطلب جاهز للاستلام": the store marked the order ReadyForPickup, so
/// the driver can pick it up now.
class OrderReadyForPickup extends DriverEvent {
  final int? orderId;
  final String? message;

  const OrderReadyForPickup({this.orderId, this.message});
}

/// Push "تم سحب طلب" or a 404 on an order: the order is no longer with the
/// driver (reassigned by the owner).
class OrderRemoved extends DriverEvent {
  final int? orderId;
  final String? message;

  const OrderRemoved({this.orderId, this.message});
}

/// The driver delivered this order (so it leaving the active list is
/// expected, not a reassignment).
class OrderDelivered extends DriverEvent {
  final int orderId;

  const OrderDelivered(this.orderId);
}

/// Freelance: the driver backed out of this order before pickup (so it
/// leaving the active list is expected).
class OrderReleased extends DriverEvent {
  final int orderId;

  const OrderReleased(this.orderId);
}

/// Profile data changed (photo...).
class ProfileChanged extends DriverEvent {
  const ProfileChanged();
}

/// Freelance push FreelanceBalanceUpdated: reload the stats and the wallet.
class WalletChanged extends DriverEvent {
  const WalletChanged();
}

/// Freelance push FreelanceOrderAvailable: reload the available orders.
class AvailableOrdersChanged extends DriverEvent {
  const AvailableOrdersChanged();
}

/// Freelance: open the "طلبات متاحة" tab (a FreelanceOrderAvailable push was tapped).
class ShowAvailableOrders extends DriverEvent {
  const ShowAvailableOrders();
}

abstract final class DriverEvents {
  static final StreamController<DriverEvent> _controller =
      StreamController<DriverEvent>.broadcast();

  static Stream<DriverEvent> get stream => _controller.stream;

  static void emit(DriverEvent event) => _controller.add(event);
}
