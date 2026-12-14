import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../feature/shared/services/driver_push_handler.dart';
import '../../firebase_options.dart';
import '../../main.dart';
import '../helpers/logger.dart';

/// FCM for a background/terminated app. Runs in its own isolate: no UI and no
/// navigation here. The system already shows `notification` messages, and the
/// orders refresh when the app comes back to the foreground.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  logger('Background push: ${message.data}');
}

/// Push notifications of the driver app (project `bayyaa-supplier`, shared
/// with the other Bayaa apps).
///
/// Pushes are sent to the driver's device token (`PUT deviceToken`), so the
/// app subscribes to no topic: a topic of the shared project would also
/// deliver the buyer apps' broadcasts to drivers.
abstract final class MessagingConfig {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Must match `default_notification_channel_id` in AndroidManifest.xml.
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'إشعارات الطلبات',
    description: 'طلبات جديدة، طلبات جاهزة للاستلام، وحالة حسابك',
    importance: Importance.max,
  );

  static const String _titleKey = '_title';

  static bool _initialized = false;

  /// Notifications tapped before the navigator was ready.
  static final List<Map<String, dynamic>> _pendingOpens = [];

  /// Call once after the first frame (the navigator must exist).
  static Future<void> initFirebaseMessaging() async {
    if (_initialized || Firebase.apps.isEmpty) return;
    _initialized = true;
    try {
      final messaging = FirebaseMessaging.instance;

      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);

      await _localNotifications.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload == null) return;
          try {
            _onOpened(Map<String, dynamic>.from(jsonDecode(payload) as Map));
          } catch (e) {
            loggerError('Bad notification payload: $e');
          }
        },
      );

      // Android 13+ and iOS: ask for permission.
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      logger('Notification permission: ${settings.authorizationStatus}');

      // Foreground: show it ourselves (FCM doesn't) and refresh the orders.
      FirebaseMessaging.onMessage.listen(_onForegroundMessage);

      // Tapped while the app was in the background.
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _onOpened(_withTitle(message)),
      );

      // Tapped while the app was terminated.
      final initial = await messaging.getInitialMessage();
      if (initial != null) _onOpened(_withTitle(initial));

      // PUT TalabatDriver/deviceToken (+ on token refresh) when logged in.
      DriverPushHandler.registerDeviceToken();

      for (final data in List.of(_pendingOpens)) {
        _onOpened(data);
      }
      _pendingOpens.clear();
    } catch (e) {
      loggerError('Initializing Firebase Messaging failed: $e');
    }
  }

  static Future<void> _onForegroundMessage(RemoteMessage message) async {
    logger('Foreground push: ${message.data}');
    // By `data.type`: refresh the orders / account right away.
    DriverPushHandler.onForegroundMessage(
      message.data,
      title: message.notification?.title,
      body: message.notification?.body,
    );

    final notification = message.notification;
    if (notification == null) return;
    try {
      await _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(_withTitle(message)),
      );
    } catch (e) {
      loggerError('Showing the local notification failed: $e');
    }
  }

  /// A notification was tapped: open the order (or home if withdrawn).
  static void _onOpened(Map<String, dynamic> data) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navigatorKey.currentState == null) {
        _pendingOpens.add(data);
        return;
      }
      DriverPushHandler.onNotificationOpened(data);
    });
  }

  static Map<String, dynamic> _withTitle(RemoteMessage message) => {
    ...message.data,
    _titleKey: message.notification?.title,
  };

  static void dispose() {
    _localNotifications.cancelAll();
  }
}
