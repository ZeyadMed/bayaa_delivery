import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../core/helpers/logger.dart';
import '../../../core/local/session_manager.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/routes/routes.dart';
import '../../../core/service_locator/service_locator.dart';
import '../../freelance/services/freelance_session.dart';
import '../data/driver_api.dart';
import '../utils/formatters.dart';
import 'driver_events.dart';

/// `data.type` of a driver push (see the backend's push contract). Every
/// push carries `type` and `userType`; `orderId`, `status`, `amount`,
/// `balance`, `statusReason` and `transactionType` only when relevant.
enum DriverPushType {
  /// The store assigned the order to its driver, or the admin assigned it to
  /// a freelance driver.
  orderAssigned('DriverOrderAssigned'),

  /// The store / admin took the order back.
  orderUnassigned('DriverOrderUnassigned'),
  orderReadyForPickup('OrderReadyForPickup'),

  /// The admin cancelled the order while the driver had it.
  orderCancelled('OrderCancelled'),

  /// Freelance: an order near the driver is open.
  freelanceOrderAvailable('FreelanceOrderAvailable'),
  freelanceAccountApproved('FreelanceAccountApproved'),
  freelanceAccountRejected('FreelanceAccountRejected'),
  freelanceAccountSuspended('FreelanceAccountSuspended'),
  freelanceAccountReactivated('FreelanceAccountReactivated'),

  /// Freelance: the admin recorded a settlement (signed `amount`, `balance`).
  freelanceBalanceUpdated('FreelanceBalanceUpdated'),

  /// A type this version doesn't know, or a push for another account type:
  /// the notification is shown, with no action.
  unknown('');

  const DriverPushType(this.apiValue);

  final String apiValue;

  bool get isAccountStatus =>
      this == freelanceAccountApproved ||
      this == freelanceAccountRejected ||
      this == freelanceAccountSuspended ||
      this == freelanceAccountReactivated;

  /// Reads `data.type`, ignoring pushes whose `userType` isn't [userType]
  /// (the logged-in account's API base).
  static DriverPushType parse(Map<String, dynamic> data, {String? userType}) {
    final pushUserType = data['userType']?.toString();
    if (userType != null &&
        pushUserType != null &&
        pushUserType.toLowerCase() != userType.toLowerCase()) {
      return unknown;
    }
    final type = data['type']?.toString().toLowerCase() ?? '';
    for (final t in values) {
      if (t != unknown && t.apiValue.toLowerCase() == type) return t;
    }
    return unknown;
  }
}

/// Turns FCM pushes into [DriverEvents] and keeps the server's device token
/// up to date. The push is recognised by `data.type` only (the title and
/// body are Arabic text for display).
abstract final class DriverPushHandler {
  static StreamSubscription<String>? _tokenRefreshSub;

  static bool get _firebaseReady => Firebase.apps.isNotEmpty;

  /// `PUT deviceToken` with the current FCM token. Call after every login and
  /// on app start when logged in. Does nothing if Firebase isn't configured.
  static Future<void> registerDeviceToken() async {
    if (!_firebaseReady || !SessionManager.isLoggedIn) return;
    try {
      // iOS: the FCM token needs the APNs token, which arrives a bit later.
      if (Platform.isIOS) {
        for (var i = 0; i < 10; i++) {
          if (await FirebaseMessaging.instance.getAPNSToken() != null) break;
          await Future<void>.delayed(const Duration(seconds: 1));
        }
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await getIt<DriverApi>().updateDeviceToken(token);
      }
      _tokenRefreshSub ??= FirebaseMessaging.instance.onTokenRefresh.listen((
        token,
      ) {
        if (SessionManager.isLoggedIn) {
          getIt<DriverApi>().updateDeviceToken(token);
        }
      });
    } catch (e) {
      loggerError('Registering the FCM token failed: $e');
    }
  }

  static DriverPushType _type(Map<String, dynamic> data) =>
      DriverPushType.parse(data, userType: SessionManager.accountType.apiBase);

  /// A push received while the app is open: refresh right away.
  static void onForegroundMessage(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) {
    if (!SessionManager.isLoggedIn) return;
    final orderId = _orderId(data);
    final type = _type(data);
    switch (type) {
      case _ when type.isAccountStatus:
        FreelanceSession.refreshAndRoute();
        DriverEvents.emit(const ProfileChanged());
      case DriverPushType.freelanceOrderAvailable:
        DriverEvents.emit(const AvailableOrdersChanged());
      case DriverPushType.orderAssigned:
        DriverEvents.emit(
          NewOrderAssigned(orderId: orderId, title: title, body: body),
        );
      case DriverPushType.orderReadyForPickup:
        DriverEvents.emit(
          OrderReadyForPickup(orderId: orderId, message: body ?? title),
        );
      case DriverPushType.orderUnassigned:
        DriverEvents.emit(
          OrderRemoved(
            orderId: orderId,
            message:
                body ??
                (SessionManager.isFreelance
                    ? 'طلب اتشال من طلباتك'
                    : 'المحل سحب طلب منك'),
          ),
        );
      case DriverPushType.orderCancelled:
        DriverEvents.emit(
          OrderRemoved(
            orderId: orderId,
            message:
                body ??
                (orderId != null ? 'الطلب #$orderId اتلغى' : 'طلب اتلغى'),
          ),
        );
      case DriverPushType.freelanceBalanceUpdated:
        DriverEvents.emit(const WalletChanged());
      case _:
        // Unknown type: the notification is shown, nothing else.
        break;
    }
  }

  /// The driver tapped a notification. Returns true when handled.
  static bool onNotificationOpened(Map<String, dynamic> data) {
    if (!SessionManager.isLoggedIn) return false;
    final type = _type(data);
    final orderId = _orderId(data);
    final router = AppRouter.router;
    switch (type) {
      case DriverPushType.unknown:
        return false;
      case _ when type.isAccountStatus:
        FreelanceSession.refreshAndRoute();
        DriverEvents.emit(const ProfileChanged());
      case DriverPushType.freelanceOrderAvailable:
        // Not Approved (yet): the home redirect sends it to the status screen.
        DriverEvents.emit(const AvailableOrdersChanged());
        router.go(Routes.home);
        DriverEvents.emit(const ShowAvailableOrders());
      case DriverPushType.freelanceBalanceUpdated:
        DriverEvents.emit(const WalletChanged());
        router.go(Routes.home);
        router.push(Routes.freelanceWallet);
      case DriverPushType.orderUnassigned || DriverPushType.orderCancelled:
        DriverEvents.emit(const OrdersChanged());
        router.go(Routes.home);
      case _:
        DriverEvents.emit(const OrdersChanged());
        router.go(Routes.home);
        if (orderId != null) router.push(Routes.orderDetails(orderId));
    }
    return true;
  }

  static void dispose() {
    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
  }

  static int? _orderId(Map<String, dynamic> data) {
    final id = parseInt(data['orderId'], -1);
    return id > 0 ? id : null;
  }
}
