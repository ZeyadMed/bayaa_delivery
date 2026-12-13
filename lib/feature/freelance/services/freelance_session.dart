import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/http/failure.dart';
import '../../../core/local/session_manager.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/routes/routes.dart';
import '../../../core/service_locator/service_locator.dart';
import '../../shared/data/driver_api.dart';
import '../../shared/models/driver_model.dart';

/// The freelance account's latest profile, and routing by its status:
///
/// - Pending / Rejected → [Routes.freelanceStatus] (or the documents form);
/// - Approved → home;
/// - Suspended, or 403 on `profile` → log out, [Routes.freelanceSuspended].
///
/// Refreshed on app start, after login, on the account status pushes and on
/// any 403 (an endpoint refused because the account isn't Approved).
abstract final class FreelanceSession {
  /// Null until the profile (or the login / register answer) arrives.
  static final ValueNotifier<DriverModel?> driver = ValueNotifier(null);

  static FreelanceStatus? get status => driver.value?.status;

  static bool get isApproved => status == FreelanceStatus.approved;

  static Future<Failure?>? _inflight;
  static bool _suspending = false;

  static void update(DriverModel value) => driver.value = value;

  static void clear() => driver.value = null;

  /// `GET profile`, then routes by status. Concurrent calls share one
  /// request. Returns the failure, if any, for the caller to show.
  static Future<Failure?> refreshAndRoute() =>
      _inflight ??= _refresh().whenComplete(() => _inflight = null);

  static Future<Failure?> _refresh() async {
    if (!SessionManager.isLoggedIn || !SessionManager.isFreelance) return null;
    final result = await getIt<DriverApi>().getProfile();
    // A 403 here was already handled by [onForbidden] (suspended).
    return result.fold((failure) => failure, (value) {
      update(value);
      route(value);
      return null;
    });
  }

  /// Sends the driver to the screen of [value]'s status.
  static void route(DriverModel value) {
    final path = _currentPath;
    switch (value.status) {
      case FreelanceStatus.suspended:
        suspend(value.statusReason);
      case FreelanceStatus.approved:
        if (path == Routes.freelanceStatus) AppRouter.router.go(Routes.home);
      case FreelanceStatus.pending || FreelanceStatus.rejected:
        if (path != Routes.freelanceStatus &&
            path != Routes.freelanceDocuments) {
          AppRouter.router.go(Routes.freelanceStatus);
        }
      case null:
        break;
    }
  }

  /// Set as [SessionManager.onFreelanceForbidden]: a request made with the
  /// stored token returned 403.
  static void onForbidden(String? message, String path) {
    if (path.endsWith('/profile')) {
      // Pending and Rejected accounts can read their profile: this one is
      // suspended.
      suspend(message);
    } else {
      refreshAndRoute();
    }
  }

  /// Logs out and shows "حسابك موقوف" with [reason].
  static Future<void> suspend(String? reason) async {
    if (_suspending || !SessionManager.isLoggedIn) return;
    _suspending = true;
    try {
      await SessionManager.clearSession();
      AppRouter.router.go(Routes.freelanceSuspended, extra: reason);
    } finally {
      _suspending = false;
    }
  }

  static String get _currentPath {
    try {
      return AppRouter.router.routerDelegate.currentConfiguration.uri.path;
    } catch (_) {
      return '';
    }
  }
}
