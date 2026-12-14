import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/local/session_manager.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/services/driver_events.dart';

enum LoadStatus { initial, loading, success, failure }

class ActiveOrdersState extends Equatable {
  final LoadStatus status;
  final List<OrderModel> orders;
  final String? errorMessage;

  /// One-shot notice ("طلب جديد", "اتسحب منك طلب"), shown when
  /// [noticeTick] changes.
  final String? notice;
  final bool noticeIsWarning;
  final int noticeTick;

  const ActiveOrdersState({
    this.status = LoadStatus.initial,
    this.orders = const [],
    this.errorMessage,
    this.notice,
    this.noticeIsWarning = false,
    this.noticeTick = 0,
  });

  ActiveOrdersState copyWith({
    LoadStatus? status,
    List<OrderModel>? orders,
    String? errorMessage,
    String? notice,
    bool? noticeIsWarning,
    int? noticeTick,
  }) => ActiveOrdersState(
    status: status ?? this.status,
    orders: orders ?? this.orders,
    errorMessage: errorMessage ?? this.errorMessage,
    notice: notice ?? this.notice,
    noticeIsWarning: noticeIsWarning ?? this.noticeIsWarning,
    noticeTick: noticeTick ?? this.noticeTick,
  );

  @override
  List<Object?> get props => [
    status,
    orders,
    errorMessage,
    notice,
    noticeIsWarning,
    noticeTick,
  ];
}

/// Orders with the driver now. Polls every [pollInterval] while the app is in
/// the foreground, and refreshes right away on pushes.
class ActiveOrdersCubit extends Cubit<ActiveOrdersState> {
  ActiveOrdersCubit(this._api) : super(const ActiveOrdersState()) {
    _eventsSub = DriverEvents.stream.listen(_onEvent);
  }

  final DriverApi _api;
  late final StreamSubscription<DriverEvent> _eventsSub;
  Timer? _pollTimer;
  bool _loading = false;

  /// Orders this device delivered (or released): them leaving the list is
  /// expected.
  final Set<int> _deliveredHere = {};

  static const Duration pollInterval = Duration(seconds: 20);

  /// Active orders are few; one page is enough.
  static const int _pageSize = 50;

  Future<void> load({bool silent = false}) async {
    if (_loading) return;
    _loading = true;
    if (!silent || state.status == LoadStatus.initial) {
      emit(state.copyWith(status: LoadStatus.loading));
    }
    final result = await _api.getOrders(
      scope: OrdersScope.active,
      pageSize: _pageSize,
    );
    _loading = false;
    if (isClosed) return;
    result.fold(
      (failure) {
        // Keep showing the last list on a failed background refresh.
        if (state.status != LoadStatus.success) {
          emit(
            state.copyWith(
              status: LoadStatus.failure,
              errorMessage: failure.message,
            ),
          );
        }
      },
      (page) {
        final wasLoaded = state.status == LoadStatus.success;
        final previous = wasLoaded
            ? state.orders.map((o) => o.id).toSet()
            : <int>{};
        final current = page.items.map((o) => o.id).toSet();
        final removed = previous.difference(current).difference(_deliveredHere);
        final added = current.difference(previous);
        _deliveredHere.removeWhere((id) => !previous.contains(id));

        String? notice;
        var warning = false;
        if (removed.isNotEmpty) {
          notice = SessionManager.isFreelance
              ? (removed.length == 1
                    ? 'الطلب #${removed.first} اتشال من طلباتك'
                    : '${removed.length} طلبات اتشالت من طلباتك')
              : removed.length == 1
              ? 'المحل سحب منك طلب #${removed.first}'
              : 'المحل سحب منك ${removed.length} طلبات';
          warning = true;
        } else if (wasLoaded && added.isNotEmpty) {
          notice = added.length == 1
              ? 'وصلك طلب جديد #${added.first}'
              : 'وصلك ${added.length} طلبات جديدة';
        }
        emit(
          state.copyWith(
            status: LoadStatus.success,
            orders: page.items,
            notice: notice,
            noticeIsWarning: warning,
            noticeTick: notice != null
                ? state.noticeTick + 1
                : state.noticeTick,
          ),
        );
      },
    );
  }

  void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(pollInterval, (_) => load(silent: true));
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void _onEvent(DriverEvent event) {
    switch (event) {
      case OrderRemoved(:final orderId):
        if (orderId != null) {
          // Drop it now, so no "removed" notice appears twice.
          _deliveredHere.add(orderId);
          final hadIt = state.orders.any((o) => o.id == orderId);
          emit(
            state.copyWith(
              orders: state.orders.where((o) => o.id != orderId).toList(),
              notice: hadIt ? (event.message ?? 'المحل سحب منك طلب') : null,
              noticeIsWarning: true,
              noticeTick: hadIt ? state.noticeTick + 1 : state.noticeTick,
            ),
          );
        }
        load(silent: true);
      case OrderDelivered(:final orderId) || OrderReleased(:final orderId):
        _deliveredHere.add(orderId);
        load(silent: true);
      case NewOrderAssigned() || OrdersChanged():
        load(silent: true);
      case OrderReadyForPickup(:final orderId, :final message):
        emit(
          state.copyWith(
            notice:
                message ??
                (orderId != null
                    ? 'الطلب #$orderId جاهز للاستلام'
                    : 'طلب جاهز للاستلام'),
            noticeIsWarning: false,
            noticeTick: state.noticeTick + 1,
          ),
        );
        load(silent: true);
      case ProfileChanged() ||
          WalletChanged() ||
          AvailableOrdersChanged() ||
          ShowAvailableOrders():
        break;
    }
  }

  @override
  Future<void> close() {
    stopPolling();
    _eventsSub.cancel();
    return super.close();
  }
}
