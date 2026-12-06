import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/data/driver_api.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/services/driver_events.dart';

class HistoryState extends Equatable {
  final List<OrderModel> orders;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int page;
  final int totalItems;
  final String? errorMessage;

  const HistoryState({
    this.orders = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.page = 0,
    this.totalItems = 0,
    this.errorMessage,
  });

  bool get isInitial => page == 0 && !isLoading && errorMessage == null;

  HistoryState copyWith({
    List<OrderModel>? orders,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? page,
    int? totalItems,
    String? errorMessage,
    bool clearError = false,
  }) => HistoryState(
    orders: orders ?? this.orders,
    isLoading: isLoading ?? this.isLoading,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    hasMore: hasMore ?? this.hasMore,
    page: page ?? this.page,
    totalItems: totalItems ?? this.totalItems,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [
    orders,
    isLoading,
    isLoadingMore,
    hasMore,
    page,
    totalItems,
    errorMessage,
  ];
}

/// Delivered orders (`scope=completed`), paginated.
class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._api) : super(const HistoryState()) {
    _eventsSub = DriverEvents.stream.listen((event) {
      // A new delivery: reload if the list was already opened.
      if (event is OrderDelivered && state.page > 0) refresh();
    });
  }

  final DriverApi _api;
  late final StreamSubscription<DriverEvent> _eventsSub;

  static const int _pageSize = 20;

  Future<void> refresh() async {
    if (state.isLoading) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _api.getOrders(
      scope: OrdersScope.completed,
      page: 1,
      pageSize: _pageSize,
    );
    if (isClosed) return;
    result.fold(
      (failure) =>
          emit(state.copyWith(isLoading: false, errorMessage: failure.message)),
      (page) => emit(
        HistoryState(
          orders: page.items,
          page: 1,
          hasMore: page.hasMore,
          totalItems: page.totalItems,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading || state.isLoadingMore) return;
    if (state.page == 0) return refresh();
    emit(state.copyWith(isLoadingMore: true));
    final result = await _api.getOrders(
      scope: OrdersScope.completed,
      page: state.page + 1,
      pageSize: _pageSize,
    );
    if (isClosed) return;
    result.fold((_) => emit(state.copyWith(isLoadingMore: false)), (page) {
      // Skip duplicates if new deliveries shifted the pages.
      final ids = state.orders.map((o) => o.id).toSet();
      emit(
        state.copyWith(
          isLoadingMore: false,
          orders: [
            ...state.orders,
            ...page.items.where((o) => !ids.contains(o.id)),
          ],
          page: page.page,
          hasMore: page.hasMore,
          totalItems: page.totalItems,
        ),
      );
    });
  }

  @override
  Future<void> close() {
    _eventsSub.cancel();
    return super.close();
  }
}
