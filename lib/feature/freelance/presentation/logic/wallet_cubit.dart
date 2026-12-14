import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/services/driver_events.dart';
import '../../data/freelance_api.dart';
import '../../models/wallet_model.dart';

class WalletState extends Equatable {
  final double? balance;
  final List<WalletTransactionModel> transactions;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int page;
  final String? errorMessage;

  const WalletState({
    this.balance,
    this.transactions = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.page = 0,
    this.errorMessage,
  });

  WalletState copyWith({
    double? balance,
    List<WalletTransactionModel>? transactions,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? page,
    String? errorMessage,
    bool clearError = false,
  }) => WalletState(
    balance: balance ?? this.balance,
    transactions: transactions ?? this.transactions,
    isLoading: isLoading ?? this.isLoading,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    hasMore: hasMore ?? this.hasMore,
    page: page ?? this.page,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [
    balance,
    transactions,
    isLoading,
    isLoadingMore,
    hasMore,
    page,
    errorMessage,
  ];
}

/// Freelance wallet: balance + paginated movements (`GET wallet`).
class WalletCubit extends Cubit<WalletState> {
  WalletCubit(this._api) : super(const WalletState()) {
    // FreelanceBalanceUpdated push (admin settlement), or a delivery.
    _eventsSub = DriverEvents.stream.listen((event) {
      if (event is WalletChanged || event is OrderDelivered) refresh();
    });
  }

  final FreelanceApi _api;
  late final StreamSubscription<DriverEvent> _eventsSub;

  static const int _pageSize = 20;

  Future<void> refresh() async {
    if (state.isLoading) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _api.getWallet(page: 1, pageSize: _pageSize);
    if (isClosed) return;
    result.fold(
      (failure) =>
          emit(state.copyWith(isLoading: false, errorMessage: failure.message)),
      (wallet) => emit(
        WalletState(
          balance: wallet.balance,
          transactions: wallet.transactions.items,
          page: 1,
          hasMore: wallet.transactions.hasMore,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading || state.isLoadingMore) return;
    if (state.page == 0) return refresh();
    emit(state.copyWith(isLoadingMore: true));
    final result = await _api.getWallet(
      page: state.page + 1,
      pageSize: _pageSize,
    );
    if (isClosed) return;
    result.fold((_) => emit(state.copyWith(isLoadingMore: false)), (wallet) {
      // Skip duplicates if new movements shifted the pages.
      final ids = state.transactions.map((t) => t.id).toSet();
      emit(
        state.copyWith(
          isLoadingMore: false,
          balance: wallet.balance,
          transactions: [
            ...state.transactions,
            ...wallet.transactions.items.where((t) => !ids.contains(t.id)),
          ],
          page: wallet.transactions.page,
          hasMore: wallet.transactions.hasMore,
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
