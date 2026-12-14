import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/http/failure.dart';
import '../../../../core/local/session_manager.dart';
import '../../../../core/service_locator/service_locator.dart';
import '../../../../extensions/context_extension.dart';
import '../../../../main.dart' show navigatorKey;
import '../../../freelance/data/freelance_api.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/services/driver_events.dart';

class OrderDetailsState extends Equatable {
  final OrderModel? order;
  final bool isLoading;
  final bool isUpdating;
  final String? errorMessage;

  /// The order isn't the driver's anymore (404 / "تم سحب طلب").
  final String? removedMessage;

  /// Set after a successful status change, shown when [doneTick] changes.
  final String? doneMessage;
  final bool justDelivered;

  /// Freelance: the driver backed out of the order.
  final bool justReleased;
  final int doneTick;

  const OrderDetailsState({
    this.order,
    this.isLoading = false,
    this.isUpdating = false,
    this.errorMessage,
    this.removedMessage,
    this.doneMessage,
    this.justDelivered = false,
    this.justReleased = false,
    this.doneTick = 0,
  });

  /// Leave the screen after the [doneMessage].
  bool get isFinished => justDelivered || justReleased;

  OrderDetailsState copyWith({
    OrderModel? order,
    bool? isLoading,
    bool? isUpdating,
    String? errorMessage,
    bool clearError = false,
    String? removedMessage,
    String? doneMessage,
    bool? justDelivered,
    bool? justReleased,
    int? doneTick,
  }) => OrderDetailsState(
    order: order ?? this.order,
    isLoading: isLoading ?? this.isLoading,
    isUpdating: isUpdating ?? this.isUpdating,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    removedMessage: removedMessage ?? this.removedMessage,
    doneMessage: doneMessage ?? this.doneMessage,
    justDelivered: justDelivered ?? this.justDelivered,
    justReleased: justReleased ?? this.justReleased,
    doneTick: doneTick ?? this.doneTick,
  );

  @override
  List<Object?> get props => [
    order,
    isLoading,
    isUpdating,
    errorMessage,
    removedMessage,
    doneMessage,
    justDelivered,
    justReleased,
    doneTick,
  ];
}

class OrderDetailsCubit extends Cubit<OrderDetailsState> {
  OrderDetailsCubit(this._api, this.orderId, {OrderModel? initial})
    : super(OrderDetailsState(order: initial)) {
    _eventsSub = DriverEvents.stream.listen((event) {
      if (event is OrderRemoved && event.orderId == orderId) {
        _markRemoved(event.message);
      } else if (event is OrderReadyForPickup &&
          (event.orderId == null || event.orderId == orderId)) {
        load();
      }
    });
  }

  static String get _reassignedMessage => SessionManager.isFreelance
      ? 'الطلب ده مبقاش معاك'
      : 'الطلب ده اتسحب منك واتحوّل لمندوب تاني';

  final DriverApi _api;
  final int orderId;
  late final StreamSubscription<DriverEvent> _eventsSub;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _api.getOrder(orderId);
    if (isClosed) return;
    result.fold((failure) {
      if (failure is NotFoundFailure) {
        _markRemoved(null, notify: true);
      } else {
        emit(state.copyWith(isLoading: false, errorMessage: failure.message));
      }
    }, (order) => emit(state.copyWith(isLoading: false, order: order)));
  }

  /// "استلمت الطلب" (→ OutForDelivery) or "تم التوصيل" (→ Delivered).
  Future<void> advance() async {
    final order = state.order;
    if (order == null || state.isUpdating) return;
    final OrderStatus next;
    if (order.canPickUp) {
      next = OrderStatus.outForDelivery;
    } else if (order.canDeliver) {
      next = OrderStatus.delivered;
    } else {
      return;
    }

    emit(state.copyWith(isUpdating: true, clearError: true));
    final result = await _api.updateOrderStatus(orderId, next);
    if (isClosed) return;
    await result.fold(
      (failure) async {
        if (failure is NotFoundFailure) {
          _markRemoved(null, notify: true);
          return;
        }
        // 409: the order changed on the server. ApiConsumer doesn't show it.
        if (failure is ConflictFailure) _showError(failure.message);
        // 400 (transition not allowed...) was already shown by ApiConsumer;
        // reload, the status may have changed on the server.
        emit(state.copyWith(isUpdating: false));
        await load();
      },
      (response) async {
        final delivered = next == OrderStatus.delivered;
        final updated = response.order;
        emit(
          state.copyWith(
            isUpdating: false,
            order: updated,
            justDelivered: delivered,
            doneMessage:
                response.message ??
                (delivered ? 'تم تسليم الطلب' : 'تمام، الطلب معاك في الطريق'),
            doneTick: state.doneTick + 1,
          ),
        );
        DriverEvents.emit(
          delivered ? OrderDelivered(orderId) : const OrdersChanged(),
        );
        // The response may not include the order: fetch the fresh one.
        if (updated == null && !delivered) await load();
      },
    );
  }

  /// Freelance: "اعتذر عن الطلب", before pickup only (400 after).
  Future<void> release() async {
    final order = state.order;
    if (order == null || !order.canRelease || state.isUpdating) return;
    emit(state.copyWith(isUpdating: true, clearError: true));
    final result = await getIt<FreelanceApi>().releaseOrder(orderId);
    if (isClosed) return;
    await result.fold(
      (failure) async {
        if (failure is NotFoundFailure) {
          _markRemoved(null, notify: true);
          return;
        }
        if (failure is ConflictFailure) _showError(failure.message);
        // 400 (already picked up) was shown by ApiConsumer.
        emit(state.copyWith(isUpdating: false));
        await load();
      },
      (message) async {
        emit(
          state.copyWith(
            isUpdating: false,
            justReleased: true,
            doneMessage: message ?? 'تمام، اعتذرت عن الطلب',
            doneTick: state.doneTick + 1,
          ),
        );
        DriverEvents.emit(OrderReleased(orderId));
      },
    );
  }

  static void _showError(String message) =>
      navigatorKey.currentContext?.showErrorMessage(message);

  void _markRemoved(String? message, {bool notify = false}) {
    if (state.removedMessage != null) return;
    final text = message ?? _reassignedMessage;
    emit(
      state.copyWith(isLoading: false, isUpdating: false, removedMessage: text),
    );
    if (notify) {
      DriverEvents.emit(OrderRemoved(orderId: orderId, message: text));
    }
  }

  @override
  Future<void> close() {
    _eventsSub.cancel();
    return super.close();
  }
}
