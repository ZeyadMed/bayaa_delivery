import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/local/session_manager.dart';
import '../../../freelance/services/freelance_session.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/models/driver_model.dart';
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

  /// The logged-in driver (freelance: routed by its status).
  final DriverModel? driver;

  /// Freelance, new number: the typed code, for the registration form. The
  /// screen moves on when [registerTick] changes.
  final String? registerCode;
  final int registerTick;

  /// Freelance login refused with 401: the account is suspended (the
  /// message carries the reason).
  final String? suspendedMessage;

  const OtpState({
    this.isVerifying = false,
    this.isResending = false,
    this.resendIn = 0,
    this.errorMessage,
    this.errorTick = 0,
    this.loggedIn = false,
    this.driver,
    this.registerCode,
    this.registerTick = 0,
    this.suspendedMessage,
  });

  OtpState copyWith({
    bool? isVerifying,
    bool? isResending,
    int? resendIn,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
    bool? loggedIn,
    DriverModel? driver,
    String? registerCode,
    int? registerTick,
    String? suspendedMessage,
  }) => OtpState(
    isVerifying: isVerifying ?? this.isVerifying,
    isResending: isResending ?? this.isResending,
    resendIn: resendIn ?? this.resendIn,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    errorTick: errorTick ?? this.errorTick,
    loggedIn: loggedIn ?? this.loggedIn,
    driver: driver ?? this.driver,
    registerCode: registerCode ?? this.registerCode,
    registerTick: registerTick ?? this.registerTick,
    suspendedMessage: suspendedMessage ?? this.suspendedMessage,
  );

  @override
  List<Object?> get props => [
    isVerifying,
    isResending,
    resendIn,
    errorMessage,
    errorTick,
    loggedIn,
    driver,
    registerCode,
    registerTick,
    suspendedMessage,
  ];
}

/// Step 2: the code the driver typed → `auth/login` (or, for a new freelance
/// number, the registration form). In test mode every store-driver number
/// accepts `000000`; `devCode` is never auto-filled.
class OtpCubit extends Cubit<OtpState> {
  OtpCubit(this._api, this.args)
    : super(OtpState(resendIn: args.resendAfterSeconds)) {
    _startCountdown(args.resendAfterSeconds);
  }

  final DriverApi _api;
  final OtpArgs args;
  Timer? _timer;

  static const int codeLength = 6;

  /// Freelance and the number has no account: the code goes to the
  /// registration form instead of `auth/login`.
  bool get registers => SessionManager.isFreelance && !args.isRegistered;

  Future<void> verify(String code) async {
    final normalized = normalizeDigits(code).trim();
    if (normalized.length != codeLength || state.isVerifying) return;
    if (registers) {
      emit(
        state.copyWith(
          clearError: true,
          registerCode: normalized,
          registerTick: state.registerTick + 1,
        ),
      );
      return;
    }
    emit(state.copyWith(isVerifying: true, clearError: true));
    final result = await _api.login(
      phoneNumber: args.phoneNumber,
      code: normalized,
    );
    await result.fold(
      (failure) async {
        if (SessionManager.isFreelance && failure.statusCode == 401) {
          emit(
            state.copyWith(
              isVerifying: false,
              suspendedMessage: failure.message,
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            isVerifying: false,
            errorMessage: failure.message,
            errorTick: state.errorTick + 1,
          ),
        );
      },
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
        if (SessionManager.isFreelance) FreelanceSession.update(driver);
        // Not awaited: login shouldn't wait for FCM. Pending freelance
        // accounts need it too, for the "تم قبول حسابك" push.
        DriverPushHandler.registerDeviceToken();
        _timer?.cancel();
        emit(
          state.copyWith(isVerifying: false, loggedIn: true, driver: driver),
        );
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
