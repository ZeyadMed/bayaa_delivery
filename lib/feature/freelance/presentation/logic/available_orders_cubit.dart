import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/http/failure.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/services/driver_events.dart';
import '../../../shared/services/location_tracker.dart';
import '../../data/freelance_api.dart';
import '../../models/available_order_model.dart';

enum AvailableOrdersStatus {
  initial,
  loading,
  success,
  failure,

  /// "متاح للشغل" is off: nothing is requested.
  notAvailable,

  /// No GPS fix (off, not allowed, or none yet): nothing is requested.
  needsLocation,
}

class AvailableOrdersState extends Equatable {
  final AvailableOrdersStatus status;
  final List<AvailableOrderModel> orders;
  final String? errorMessage;

  /// Orders whose "قبول" request is running (buttons disabled).
  final Set<int> accepting;

  /// One-shot notice ("للأسف الطلب ده اتاخد"), shown when [noticeTick]
  /// changes.
  final String? notice;
  final int noticeTick;

  /// The order just accepted: open its details when [acceptedTick] changes.
  final OrderModel? accepted;
  final int acceptedTick;

  const AvailableOrdersState({
    this.status = AvailableOrdersStatus.initial,
    this.orders = const [],
    this.errorMessage,
    this.accepting = const {},
    this.notice,
    this.noticeTick = 0,
    this.accepted,
    this.acceptedTick = 0,
  });

  AvailableOrdersState copyWith({
    AvailableOrdersStatus? status,
    List<AvailableOrderModel>? orders,
    String? errorMessage,
    Set<int>? accepting,
    String? notice,
    int? noticeTick,
    OrderModel? accepted,
    int? acceptedTick,
  }) => AvailableOrdersState(
    status: status ?? this.status,
    orders: orders ?? this.orders,
    errorMessage: errorMessage ?? this.errorMessage,
    accepting: accepting ?? this.accepting,
    notice: notice ?? this.notice,
    noticeTick: noticeTick ?? this.noticeTick,
    accepted: accepted ?? this.accepted,
    acceptedTick: acceptedTick ?? this.acceptedTick,
  );

  @override
  List<Object?> get props => [
    status,
    orders,
    errorMessage,
    accepting,
    notice,
    noticeTick,
    accepted,
    acceptedTick,
  ];
}

/// Freelance "طلبات متاحة": open orders near the driver. Polls every
/// [pollInterval] while the app is in the foreground and the driver is
/// available, and reloads on the FreelanceOrderAvailable push. The first driver to
/// accept gets the order.
class AvailableOrdersCubit extends Cubit<AvailableOrdersState> {
  AvailableOrdersCubit(this._api, this._tracker)
    : super(const AvailableOrdersState()) {
    _eventsSub = DriverEvents.stream.listen((event) {
      if (event is AvailableOrdersChanged ||
          event is OrderDelivered ||
          event is OrderReleased) {
        load(silent: true);
      }
    });
  }

  final FreelanceApi _api;
  final DriverLocationTracker _tracker;
  late final StreamSubscription<DriverEvent> _eventsSub;
  Timer? _pollTimer;
  bool _loading = false;
  bool _isAvailable = false;

  static const Duration pollInterval = Duration(seconds: 15);

  /// From the "متاح للشغل" switch (via the shell).
  void setAvailable(bool isAvailable) {
    if (_isAvailable == isAvailable &&
        state.status != AvailableOrdersStatus.initial) {
      return;
    }
    _isAvailable = isAvailable;
    load();
  }

  Future<void> load({bool silent = false}) async {
    if (_loading || isClosed) return;
    if (!_isAvailable) {
      emit(
        state.copyWith(
          status: AvailableOrdersStatus.notAvailable,
          orders: const [],
        ),
      );
      return;
    }
    _loading = true;
    // Background refreshes keep what's on screen (list, CTA or error).
    if (!silent ||
        state.status == AvailableOrdersStatus.initial ||
        state.status == AvailableOrdersStatus.notAvailable) {
      emit(state.copyWith(status: AvailableOrdersStatus.loading));
    }
    try {
      final position = await _tracker.currentPosition();
      if (isClosed) return;
      if (position == null) {
        emit(
          state.copyWith(
            status: AvailableOrdersStatus.needsLocation,
            orders: const [],
          ),
        );
        return;
      }
      final result = await _api.getAvailableOrders(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (isClosed) return;
      result.fold(
        (failure) {
          // Keep the last list on a failed background refresh.
          if (silent && state.status == AvailableOrdersStatus.success) return;
          emit(
            state.copyWith(
              status: AvailableOrdersStatus.failure,
              errorMessage: failure.message,
            ),
          );
        },
        (orders) => emit(
          state.copyWith(status: AvailableOrdersStatus.success, orders: orders),
        ),
      );
    } finally {
      _loading = false;
    }
  }

  Future<void> accept(int orderId) async {
    if (state.accepting.contains(orderId)) return;
    emit(state.copyWith(accepting: {...state.accepting, orderId}));
    final result = await _api.acceptOrder(orderId);
    if (isClosed) return;
    final accepting = {...state.accepting}..remove(orderId);
    final withoutIt = state.orders.where((o) => o.id != orderId).toList();
    result.fold(
      (failure) {
        if (failure is ConflictFailure) {
          // Someone else got there first.
          emit(
            state.copyWith(
              accepting: accepting,
              orders: withoutIt,
              notice: failure.message,
              noticeTick: state.noticeTick + 1,
            ),
          );
        } else {
          // 400 (3 active orders, out of range, not available anymore) was
          // shown by ApiConsumer; the list may be stale.
          emit(state.copyWith(accepting: accepting));
          load(silent: true);
        }
      },
      (order) {
        emit(
          state.copyWith(
            accepting: accepting,
            orders: withoutIt,
            accepted: order,
            acceptedTick: state.acceptedTick + 1,
          ),
        );
        DriverEvents.emit(const OrdersChanged());
      },
    );
  }

  void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(pollInterval, (_) {
      if (_isAvailable) load(silent: true);
    });
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  Future<void> close() {
    stopPolling();
    _eventsSub.cancel();
    return super.close();
  }
}
