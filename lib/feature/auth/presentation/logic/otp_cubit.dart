import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/local/session_manager.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/services/driver_push_handler.dart';
import '../../../shared/utils/formatters.dart';
import '../../models/otp_args.dart';

class OtpState extends Equatable {
  final bool isVerifying;
  final bool isResending;

  /// Seconds before "إعادة الإرسال" is enabled.
  final int resendIn;
  final String? errorMessage;

  /// Increments on each error, so the screen can clear the code field.
  final int errorTick;
  final bool loggedIn;

  const OtpState({
    this.isVerifying = false,
    this.isResending = false,
    this.resendIn = 0,
    this.errorMessage,
    this.errorTick = 0,
    this.loggedIn = false,
  });

  OtpState copyWith({
    bool? isVerifying,
    bool? isResending,
    int? resendIn,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
    bool? loggedIn,
  }) => OtpState(
    isVerifying: isVerifying ?? this.isVerifying,
    isResending: isResending ?? this.isResending,
    resendIn: resendIn ?? this.resendIn,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    errorTick: errorTick ?? this.errorTick,
    loggedIn: loggedIn ?? this.loggedIn,
  );

  @override
  List<Object?> get props => [
    isVerifying,
    isResending,
    resendIn,
    errorMessage,
    errorTick,
    loggedIn,
  ];
}

/// Step 2: the code the driver typed → `auth/login`. In test mode every
/// number accepts `000000`; `devCode` is never auto-filled.
class OtpCubit extends Cubit<OtpState> {
  OtpCubit(this._api, this.args)
    : super(OtpState(resendIn: args.resendAfterSeconds)) {
    _startCountdown(args.resendAfterSeconds);
  }

  final DriverApi _api;
  final OtpArgs args;
  Timer? _timer;

  static const int codeLength = 6;

  Future<void> verify(String code) async {
    final normalized = normalizeDigits(code).trim();
    if (normalized.length != codeLength || state.isVerifying) return;
    emit(state.copyWith(isVerifying: true, clearError: true));
    final result = await _api.login(
      phoneNumber: args.phoneNumber,
      code: normalized,
    );
    await result.fold(
      (failure) async => emit(
        state.copyWith(
          isVerifying: false,
          errorMessage: failure.message,
          errorTick: state.errorTick + 1,
        ),
      ),
      (driver) async {
        final token = driver.token;
        if (token == null) {
          emit(
            state.copyWith(
              isVerifying: false,
              errorMessage: 'السيرفر مارجّعش توكن، حاول تاني',
              errorTick: state.errorTick + 1,
            ),
          );
          return;
        }
        await SessionManager.saveToken(token);
        // Not awaited: login shouldn't wait for FCM.
        DriverPushHandler.registerDeviceToken();
        _timer?.cancel();
        emit(state.copyWith(isVerifying: false, loggedIn: true));
      },
    );
  }

  Future<void> resend() async {
    if (state.resendIn > 0 || state.isResending) return;
    emit(state.copyWith(isResending: true, clearError: true));
    final result = await _api.sendOtp(args.phoneNumber);
    result.fold(
      (failure) => emit(
        state.copyWith(isResending: false, errorMessage: failure.message),
      ),
      (newArgs) {
        emit(state.copyWith(isResending: false));
        _startCountdown(newArgs.resendAfterSeconds);
      },
    );
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    emit(state.copyWith(resendIn: seconds));
    if (seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = state.resendIn - 1;
      if (left <= 0) timer.cancel();
      if (!isClosed) emit(state.copyWith(resendIn: left < 0 ? 0 : left));
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
