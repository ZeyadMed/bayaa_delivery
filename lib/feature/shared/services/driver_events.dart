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

/// Profile data changed (photo...).
class ProfileChanged extends DriverEvent {
  const ProfileChanged();
}

abstract final class DriverEvents {
  static final StreamController<DriverEvent> _controller =
      StreamController<DriverEvent>.broadcast();

  static Stream<DriverEvent> get stream => _controller.stream;

  static void emit(DriverEvent event) => _controller.add(event);
}
