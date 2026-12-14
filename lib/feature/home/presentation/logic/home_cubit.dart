import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/http/either.dart';
import '../../../../core/local/session_manager.dart';
import '../../../freelance/services/freelance_session.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/models/driver_model.dart';
import '../../../shared/models/driver_stats_model.dart';
import '../../../shared/services/driver_events.dart';

class HomeState extends Equatable {
  final DriverModel? driver;
  final DriverStatsModel? stats;
  final bool isLoading;
  final bool isTogglingAvailability;
  final String? errorMessage;

  /// One-shot message (e.g. the availability response), shown when
  /// [messageTick] changes.
  final String? message;
  final int messageTick;

  const HomeState({
    this.driver,
    this.stats,
    this.isLoading = false,
    this.isTogglingAvailability = false,
    this.errorMessage,
    this.message,
    this.messageTick = 0,
  });

  bool get isAvailable => stats?.isAvailable ?? driver?.isAvailable ?? false;

  int get activeOrders => stats?.activeOrders ?? driver?.activeOrdersCount ?? 0;

  HomeState copyWith({
    DriverModel? driver,
    DriverStatsModel? stats,
    bool? isLoading,
    bool? isTogglingAvailability,
    String? errorMessage,
    bool clearError = false,
    String? message,
    int? messageTick,
  }) => HomeState(
    driver: driver ?? this.driver,
    stats: stats ?? this.stats,
    isLoading: isLoading ?? this.isLoading,
    isTogglingAvailability:
        isTogglingAvailability ?? this.isTogglingAvailability,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    message: message ?? this.message,
    messageTick: messageTick ?? this.messageTick,
  );

  @override
  List<Object?> get props => [
    driver,
    stats,
    isLoading,
    isTogglingAvailability,
    errorMessage,
    message,
    messageTick,
  ];
}

/// Profile + stats + the "متاح للشغل" switch.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._api) : super(const HomeState()) {
    _eventsSub = DriverEvents.stream.listen((event) {
      switch (event) {
        case ProfileChanged():
          loadProfile();
        case AvailableOrdersChanged() || ShowAvailableOrders():
          break;
        case OrdersChanged() ||
            NewOrderAssigned() ||
            OrderRemoved() ||
            OrderDelivered() ||
            OrderReleased() ||
            OrderReadyForPickup() ||
            WalletChanged():
          refreshStats();
      }
    });
  }

  final DriverApi _api;
  late final StreamSubscription<DriverEvent> _eventsSub;

  Future<void> load() async {
    emit(state.copyWith(isLoading: state.driver == null, clearError: true));
    await Future.wait([loadProfile(), refreshStats()]);
    if (!isClosed) emit(state.copyWith(isLoading: false));
  }

  Future<void> loadProfile() async {
    final result = await _api.getProfile();
    if (isClosed) return;
    result.fold(
      (failure) {
        if (state.driver == null) {
          emit(state.copyWith(errorMessage: failure.message));
        }
      },
      (driver) {
        if (SessionManager.isFreelance) FreelanceSession.update(driver);
        emit(state.copyWith(driver: driver, clearError: true));
      },
    );
  }

  Future<void> refreshStats() async {
    final result = await _api.getStats();
    if (isClosed) return;
    result.fold((_) {}, (stats) => emit(state.copyWith(stats: stats)));
  }

  Future<void> setAvailability(bool isAvailable) async {
    if (state.isTogglingAvailability) return;
    emit(state.copyWith(isTogglingAvailability: true));
    final result = await _api.setAvailability(isAvailable);
    if (isClosed) return;
    if (result.isSuccess) {
      final message = result.getOrThrow();
      emit(
        state.copyWith(
          isTogglingAvailability: false,
          driver: state.driver?.copyWith(isAvailable: isAvailable),
          stats: (state.stats ?? const DriverStatsModel()).copyWith(
            isAvailable: isAvailable,
          ),
          message:
              message ??
              (isAvailable ? 'انت متاح للشغل دلوقتي' : 'انت مش متاح دلوقتي'),
          messageTick: state.messageTick + 1,
        ),
      );
      // The message may mention remaining orders; stats show them too.
      refreshStats();
    } else {
      // The error was already shown by ApiConsumer.
      emit(state.copyWith(isTogglingAvailability: false));
    }
  }

  @override
  Future<void> close() {
    _eventsSub.cancel();
    return super.close();
  }
}
