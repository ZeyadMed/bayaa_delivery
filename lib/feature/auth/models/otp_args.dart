/// `sendOtp` response, passed to the OTP screen.
class OtpArgs {
  final String phoneNumber;
  final int expiresInSeconds;
  final int resendAfterSeconds;

  /// Freelance only: false means the number has no account yet, so the code
  /// is kept for the registration form instead of logging in. Store drivers
  /// are always registered (the store owner creates them).
  final bool isRegistered;

  /// Test servers only. Shown in debug builds, never in release.
  final String? devCode;

  const OtpArgs({
    required this.phoneNumber,
    required this.expiresInSeconds,
    required this.resendAfterSeconds,
    this.isRegistered = true,
    this.devCode,
  });
}
