import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:bayaa_delivery/core/routes/routes.dart';
import 'package:bayaa_delivery/main.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: Routes.splash,
    navigatorKey: navigatorKey,
    routes: [
      // TODO: replace with the real splash screen once it is added.
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const Scaffold(),
      ),
    ],
  );
}
