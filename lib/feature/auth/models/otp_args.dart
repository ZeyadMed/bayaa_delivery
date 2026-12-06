/// `sendOtp` response, passed to the OTP screen. `devCode` is ignored on
/// purpose: the driver must type the code.
class OtpArgs {
  final String phoneNumber;
  final int expiresInSeconds;
  final int resendAfterSeconds;

  const OtpArgs({
    required this.phoneNumber,
    required this.expiresInSeconds,
    required this.resendAfterSeconds,
  });
}
