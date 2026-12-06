import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/http/failure.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/utils/formatters.dart';
import '../../models/otp_args.dart';

class LoginState extends Equatable {
  final bool isLoading;

  /// Shown under the phone field (e.g. "الرقم ده مش مسجل كمندوب ...").
  final String? errorMessage;

  /// Set once the code was sent: the screen moves to the OTP step.
  final OtpArgs? otpArgs;

  const LoginState({this.isLoading = false, this.errorMessage, this.otpArgs});

  @override
  List<Object?> get props => [isLoading, errorMessage, otpArgs];
}

/// Step 1: phone number → `auth/sendOtp`.
class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._api) : super(const LoginState());

  final DriverApi _api;

  /// Egyptian mobile: 11 digits starting with 010, 011, 012 or 015.
  static final RegExp _phoneRegex = RegExp(r'^01[0125]\d{8}$');

  static String normalize(String phone) =>
      normalizeDigits(phone).replaceAll(RegExp(r'[\s-]'), '');

  static String? validate(String? phone) {
    final value = normalize(phone ?? '');
    if (value.isEmpty) return 'اكتب رقم موبايلك';
    if (!_phoneRegex.hasMatch(value)) {
      return 'الرقم لازم يكون 11 رقم ويبدأ بـ 01';
    }
    return null;
  }

  Future<void> sendOtp(String phone) async {
    if (state.isLoading) return;
    emit(const LoginState(isLoading: true));
    final result = await _api.sendOtp(normalize(phone));
    result.fold(
      (failure) => emit(
        LoginState(
          errorMessage: failure is NotFoundFailure
              ? failure.message
              : (failure.message.startsWith('Received') ||
                    failure.message.startsWith('Unexpected'))
              ? 'حصلت مشكلة، حاول تاني'
              : failure.message,
        ),
      ),
      (args) => emit(LoginState(otpArgs: args)),
    );
  }

  /// After navigating to the OTP screen.
  void consumeOtpArgs() => emit(const LoginState());
}
