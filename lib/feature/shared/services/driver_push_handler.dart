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

/// Turns FCM pushes into [DriverEvents] and keeps the server's device token
/// up to date.
///
/// The exact push payload isn't documented yet, so the type is read from
/// `data.type` when sent, else guessed from the title ("طلب جديد" /
/// "تم سحب طلب" / "الطلب جاهز للاستلام", and for freelance drivers "طلب توصيل متاح" and the account
/// status titles). The order id is read from `orderId`, `order_id` or `id`.
abstract final class DriverPushHandler {
  static StreamSubscription<String>? _tokenRefreshSub;

  static bool get _firebaseReady => Firebase.apps.isNotEmpty;

  /// Freelance account status pushes: refresh the profile and route.
  static const List<String> _accountStatusTitles = [
    'تم قبول حسابك',
    'تم رفض طلب التسجيل',
    'تم إيقاف حسابك',
    'تم تفعيل حسابك',
  ];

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

  /// A push received while the app is open: refresh right away.
  static void onForegroundMessage(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) {
    if (!SessionManager.isLoggedIn) return;
    final orderId = _orderId(data);
    switch (_type(data, title)) {
      case _PushType.accountStatus:
        FreelanceSession.refreshAndRoute();
        DriverEvents.emit(const ProfileChanged());
      case _PushType.availableOrder:
        DriverEvents.emit(const AvailableOrdersChanged());
      case _PushType.newOrder:
        DriverEvents.emit(
          NewOrderAssigned(orderId: orderId, title: title, body: body),
        );
      case _PushType.orderReady:
        DriverEvents.emit(
          OrderReadyForPickup(orderId: orderId, message: body ?? title),
        );
      case _PushType.orderRemoved:
        DriverEvents.emit(
          OrderRemoved(
            orderId: orderId,
            message:
                body ??
                title ??
                (SessionManager.isFreelance
                    ? 'طلب اتشال من طلباتك'
                    : 'المحل سحب طلب منك'),
          ),
        );
      case _PushType.other:
        DriverEvents.emit(const OrdersChanged());
    }
  }

  /// The driver tapped a notification. Returns true when handled.
  static bool onNotificationOpened(Map<String, dynamic> data) {
    if (!SessionManager.isLoggedIn) return false;
    final title = data['_title']?.toString();
    final type = _type(data, title);
    if (type == _PushType.accountStatus) {
      FreelanceSession.refreshAndRoute();
      DriverEvents.emit(const ProfileChanged());
      return true;
    }
    // Not Approved (yet): the home redirect sends it to the status screen.
    if (type == _PushType.availableOrder) {
      DriverEvents.emit(const AvailableOrdersChanged());
      AppRouter.router.go(Routes.home);
      DriverEvents.emit(const ShowAvailableOrders());
      return true;
    }
    final orderId = _orderId(data);
    DriverEvents.emit(const OrdersChanged());
    AppRouter.router.go(Routes.home);
    if (orderId != null && type != _PushType.orderRemoved) {
      AppRouter.router.push(Routes.orderDetails(orderId));
    }
    return true;
  }

  static void dispose() {
    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
  }

  static int? _orderId(Map<String, dynamic> data) {
    for (final key in const ['orderId', 'order_id', 'OrderId', 'id']) {
      final id = parseInt(data[key], -1);
      if (id > 0) return id;
    }
    return null;
  }

  static _PushType _type(Map<String, dynamic> data, String? title) {
    final t = title ?? '';
    // Freelance titles first: "طلب توصيل متاح" must not be read as a
    // generic "new order" from the type field.
    if (SessionManager.isFreelance) {
      if (_accountStatusTitles.any(t.contains)) return _PushType.accountStatus;
      if (t.contains('طلب توصيل متاح')) return _PushType.availableOrder;
    }
    final type = (data['type'] ?? data['Type'] ?? '').toString().toLowerCase();
    if (type.contains('ready') || t.contains('جاهز للاستلام')) {
      return _PushType.orderReady;
    }
    if (type.contains('unassign') ||
        type.contains('removed') ||
        type.contains('withdraw')) {
      return _PushType.orderRemoved;
    }
    if (type.contains('assign') || type.contains('new')) {
      return _PushType.newOrder;
    }
    if (t.contains('سحب')) return _PushType.orderRemoved;
    if (t.contains('طلب جديد')) return _PushType.newOrder;
    return _PushType.other;
  }
}

enum _PushType {
  accountStatus,
  availableOrder,
  newOrder,
  orderReady,
  orderRemoved,
  other,
}
