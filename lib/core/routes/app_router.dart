import 'package:bayaa_delivery/core/local/session_manager.dart';
import 'package:bayaa_delivery/core/routes/routes.dart';
import 'package:bayaa_delivery/feature/auth/models/otp_args.dart';
import 'package:bayaa_delivery/feature/auth/presentation/view/login_screen.dart';
import 'package:bayaa_delivery/feature/auth/presentation/view/otp_screen.dart';
import 'package:bayaa_delivery/feature/order_details/presentation/view/order_details_screen.dart';
import 'package:bayaa_delivery/feature/shared/models/order_model.dart';
import 'package:bayaa_delivery/feature/shell/presentation/view/driver_shell.dart';
import 'package:bayaa_delivery/main.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  static const Set<String> _publicRoutes = {Routes.login, Routes.otp};

  static final GoRouter router = GoRouter(
    initialLocation: Routes.splash,
    navigatorKey: navigatorKey,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final loggedIn = SessionManager.isLoggedIn;
      if (location == Routes.splash) {
        return loggedIn ? Routes.home : Routes.login;
      }
      final isPublic = _publicRoutes.contains(location);
      if (!loggedIn && !isPublic) return Routes.login;
      if (loggedIn && isPublic) return Routes.home;
      return null;
    },
    routes: [
      // Never shown: the redirect above picks login or home.
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const Scaffold(),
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
        path: Routes.home,
        builder: (context, state) => const DriverShell(),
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
