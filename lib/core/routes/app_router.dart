import 'package:bayaa_delivery/core/local/session_manager.dart';
import 'package:bayaa_delivery/core/routes/routes.dart';
import 'package:bayaa_delivery/feature/auth/models/otp_args.dart';
import 'package:bayaa_delivery/feature/auth/presentation/view/account_type_screen.dart';
import 'package:bayaa_delivery/feature/auth/presentation/view/login_screen.dart';
import 'package:bayaa_delivery/feature/auth/presentation/view/otp_screen.dart';
import 'package:bayaa_delivery/feature/freelance/models/register_args.dart';
import 'package:bayaa_delivery/feature/freelance/presentation/view/freelance_form_screen.dart';
import 'package:bayaa_delivery/feature/freelance/presentation/view/freelance_status_screen.dart';
import 'package:bayaa_delivery/feature/freelance/presentation/view/wallet_screen.dart';
import 'package:bayaa_delivery/feature/freelance/services/freelance_session.dart';
import 'package:bayaa_delivery/feature/order_details/presentation/view/order_details_screen.dart';
import 'package:bayaa_delivery/feature/shared/models/order_model.dart';
import 'package:bayaa_delivery/feature/shell/presentation/view/driver_shell.dart';
import 'package:bayaa_delivery/main.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  static const Set<String> _publicRoutes = {
    Routes.start,
    Routes.login,
    Routes.otp,
    Routes.freelanceRegister,
    Routes.freelanceSuspended,
  };

  /// Freelance screens for a logged-in account that isn't Approved.
  static const Set<String> _freelanceAccountRoutes = {
    Routes.freelanceStatus,
    Routes.freelanceDocuments,
  };

  /// Where a logged-in driver lands: home, or for a freelance account not
  /// known to be Approved, the status screen (which reads the profile).
  static String get _loggedInHome =>
      SessionManager.isFreelance && !FreelanceSession.isApproved
      ? Routes.freelanceStatus
      : Routes.home;

  static final GoRouter router = GoRouter(
    initialLocation: Routes.splash,
    navigatorKey: navigatorKey,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final loggedIn = SessionManager.isLoggedIn;
      if (location == Routes.splash) {
        return loggedIn ? _loggedInHome : Routes.start;
      }
      final isPublic = _publicRoutes.contains(location);
      if (!loggedIn) return isPublic ? null : Routes.start;
      if (isPublic) return _loggedInHome;
      if (_freelanceAccountRoutes.contains(location)) {
        return SessionManager.isFreelance ? null : Routes.home;
      }
      // Freelance home and orders need an Approved account.
      if (SessionManager.isFreelance && !FreelanceSession.isApproved) {
        return Routes.freelanceStatus;
      }
      return null;
    },
    routes: [
      // Never shown: the redirect above picks the first screen.
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const Scaffold(),
      ),
      GoRoute(
        path: Routes.start,
        builder: (context, state) => const AccountTypeScreen(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: Routes.otp,
        redirect: (context, state) =>
            state.extra is OtpArgs ? null : Routes.login,
        builder: (context, state) => OtpScreen(args: state.extra! as OtpArgs),
      ),
      GoRoute(
        path: Routes.freelanceRegister,
        redirect: (context, state) =>
            state.extra is RegisterArgs ? null : Routes.login,
        builder: (context, state) =>
            FreelanceFormScreen(register: state.extra! as RegisterArgs),
      ),
      GoRoute(
        path: Routes.freelanceSuspended,
        builder: (context, state) => FreelanceSuspendedScreen(
          reason: state.extra is String ? state.extra! as String : null,
        ),
      ),
      GoRoute(
        path: Routes.freelanceStatus,
        builder: (context, state) => const FreelanceStatusScreen(),
      ),
      GoRoute(
        path: Routes.freelanceDocuments,
        builder: (context, state) => const FreelanceFormScreen(),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const DriverShell(),
      ),
      GoRoute(
        path: Routes.freelanceWallet,
        redirect: (context, state) =>
            SessionManager.isFreelance ? null : Routes.home,
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: '/order/:id',
        redirect: (context, state) =>
            int.tryParse(state.pathParameters['id'] ?? '') == null
            ? Routes.home
            : null,
        builder: (context, state) => OrderDetailsScreen(
          orderId: int.parse(state.pathParameters['id']!),
          initial: state.extra is OrderModel
              ? state.extra! as OrderModel
              : null,
        ),
      ),
    ],
  );
}
