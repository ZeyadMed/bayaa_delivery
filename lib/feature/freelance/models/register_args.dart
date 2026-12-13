/// Passed from the OTP screen to the registration form: the code isn't
/// verified on its own, `register` checks it with the rest of the data.
class RegisterArgs {
  final String phoneNumber;
  final String code;

  const RegisterArgs({required this.phoneNumber, required this.code});
}
