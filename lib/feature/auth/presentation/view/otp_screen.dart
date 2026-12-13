import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../../../../core/local/session_manager.dart';
import '../../../../core/routes/routes.dart';
import '../../../../core/service_locator/service_locator.dart';
import '../../../freelance/models/register_args.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/models/driver_model.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../models/otp_args.dart';
import '../logic/otp_cubit.dart';

class OtpScreen extends StatelessWidget {
  const OtpScreen({super.key, required this.args});

  final OtpArgs args;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OtpCubit(getIt<DriverApi>(), args),
      child: const _OtpView(),
    );
  }
}

class _OtpView extends StatefulWidget {
  const _OtpView();

  @override
  State<_OtpView> createState() => _OtpViewState();
}

class _OtpViewState extends State<_OtpView> {
  // Disposed by PinCodeTextField (autoDisposeControllers).
  final _codeController = TextEditingController();
  String _code = '';

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OtpCubit>();
    final args = cubit.args;
    return MultiBlocListener(
      listeners: [
        BlocListener<OtpCubit, OtpState>(
          listener: (context, state) {
            if (state.loggedIn) {
              final freelancePending =
                  SessionManager.isFreelance &&
                  state.driver?.status != FreelanceStatus.approved;
              context.go(
                freelancePending ? Routes.freelanceStatus : Routes.home,
              );
            } else if (state.errorMessage != null) {
              _codeController.clear();
              setState(() => _code = '');
            }
          },
          listenWhen: (p, c) =>
              (c.loggedIn && !p.loggedIn) || c.errorTick != p.errorTick,
        ),
        BlocListener<OtpCubit, OtpState>(
          listenWhen: (p, c) => c.registerTick != p.registerTick,
          listener: (context, state) => context.pushReplacement(
            Routes.freelanceRegister,
            extra: RegisterArgs(
              phoneNumber: args.phoneNumber,
              code: state.registerCode!,
            ),
          ),
        ),
        BlocListener<OtpCubit, OtpState>(
          listenWhen: (p, c) =>
              c.suspendedMessage != null && p.suspendedMessage == null,
          listener: (context, state) => context.go(
            Routes.freelanceSuspended,
            extra: state.suspendedMessage,
          ),
        ),
      ],
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(backgroundColor: Colors.white),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'اكتب كود التأكيد',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    text: 'بعتنا كود من 6 أرقام على ',
                    children: [
                      TextSpan(
                        text: args.phoneNumber,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: DriverColors.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  'الكود صالح لمدة ${(args.expiresInSeconds / 60).ceil()} دقيقة',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: DriverColors.muted,
                  ),
                ),
                const SizedBox(height: 28),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: PinCodeTextField(
                    appContext: context,
                    length: OtpCubit.codeLength,
                    controller: _codeController,
                    autoFocus: true,
                    keyboardType: TextInputType.number,
                    animationType: AnimationType.fade,
                    enableActiveFill: true,
                    cursorColor: DriverColors.primary,
                    textStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                    pinTheme: PinTheme(
                      shape: PinCodeFieldShape.box,
                      borderRadius: BorderRadius.circular(12),
                      fieldHeight: 54,
                      fieldWidth: 46,
                      activeColor: DriverColors.primary,
                      selectedColor: DriverColors.available,
                      inactiveColor: DriverColors.border,
                      activeFillColor: Colors.white,
                      selectedFillColor: Colors.white,
                      inactiveFillColor: DriverColors.background,
                    ),
                    onChanged: (value) => setState(() => _code = value),
                    onCompleted: cubit.verify,
                  ),
                ),
                BlocBuilder<OtpCubit, OtpState>(
                  buildWhen: (p, c) => p.errorMessage != c.errorMessage,
                  builder: (context, state) => state.errorMessage == null
                      ? const SizedBox.shrink()
                      : Text(
                          state.errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: DriverColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
                // Test mode: no SMS yet. Store drivers accept 000000; the
                // freelance API sends `devCode`. Never shown in release.
                if (kDebugMode)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'وضع التجربة: الكود ${args.devCode ?? '000000'}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: DriverColors.muted,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                BlocBuilder<OtpCubit, OtpState>(
                  buildWhen: (p, c) => p.isVerifying != c.isVerifying,
                  builder: (context, state) => FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: DriverColors.primary,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed:
                        state.isVerifying || _code.length != OtpCubit.codeLength
                        ? null
                        : () => cubit.verify(_code),
                    child: state.isVerifying
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            cubit.registers ? 'كمّل التسجيل' : 'دخول',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                BlocBuilder<OtpCubit, OtpState>(
                  buildWhen: (p, c) =>
                      p.resendIn != c.resendIn ||
                      p.isResending != c.isResending,
                  builder: (context, state) {
                    if (state.isResending) {
                      return const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      );
                    }
                    if (state.resendIn > 0) {
                      return Text(
                        'تقدر تطلب كود جديد بعد ${_mmss(state.resendIn)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: DriverColors.muted),
                      );
                    }
                    return TextButton(
                      onPressed: cubit.resend,
                      child: const Text('ابعت الكود تاني'),
                    );
                  },
                ),
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('غيّر الرقم'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _mmss(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
