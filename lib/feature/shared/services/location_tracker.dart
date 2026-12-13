import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/helpers/logger.dart';
import '../../../core/local/session_manager.dart';
import '../data/driver_api.dart';

/// Result of [DriverLocationTracker.ensurePermission].
enum LocationAccess { granted, serviceDisabled, denied, deniedForever }

/// Sends the driver's location every [interval] while they are available
/// **or** carrying active orders; stops otherwise.
///
/// On Android a foreground service (with a fixed notification) keeps updates
/// going while the app is in the background. On iOS background updates need
/// the `location` background mode (see Info.plist).
class DriverLocationTracker {
  DriverLocationTracker(this._api);

  final DriverApi _api;

  static const Duration interval = Duration(seconds: 30);

  /// `true` while location is being sent. Listen to show a status line.
  final ValueNotifier<bool> isTracking = ValueNotifier(false);

  /// Last permission check, shown on the home screen when not granted.
  final ValueNotifier<LocationAccess?> access = ValueNotifier(null);

  StreamSubscription<Position>? _positionSub;
  Timer? _timer;
  Position? _lastPosition;
  bool _sending = false;
  bool _explainedOnce = false;

  /// Starts or stops tracking. [context] is used to explain the permission
  /// (in Arabic) before the system dialog; without it, no dialog is shown.
  Future<void> setShouldTrack(bool shouldTrack, {BuildContext? context}) async {
    if (!shouldTrack) {
      stop();
      return;
    }
    if (isTracking.value) return;
    final result = await ensurePermission(context: context);
    if (result == LocationAccess.granted) await _start();
  }

  /// Checks the location service and permission, explaining why it's needed
  /// before asking.
  Future<LocationAccess> ensurePermission({BuildContext? context}) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      access.value = LocationAccess.serviceDisabled;
      return LocationAccess.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      if (context != null && context.mounted && !_explainedOnce) {
        _explainedOnce = true;
        final ok = await _explain(context);
        if (!ok) {
          access.value = LocationAccess.denied;
          return LocationAccess.denied;
        }
      }
      permission = await Geolocator.requestPermission();
    }
    final LocationAccess result = switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      _ => LocationAccess.denied,
    };
    access.value = result;
    return result;
  }

  /// Opens the right settings page for [access].
  Future<void> openSettings() async {
    if (access.value == LocationAccess.serviceDisabled) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  Future<void> _start() async {
    if (isTracking.value) return;
    isTracking.value = true;
    try {
      _positionSub = Geolocator.getPositionStream(locationSettings: _settings())
          .listen(
            (position) {
              final isFirst = _lastPosition == null;
              _lastPosition = position;
              if (isFirst) _send();
            },
            onError: (Object e) {
              loggerError('Location stream error: $e');
            },
          );
      _timer = Timer.periodic(interval, (_) => _send());
    } catch (e) {
      loggerError('Starting location tracking failed: $e');
      stop();
    }
  }

  /// The driver's position for a request that needs it now (freelance
  /// `orders/available`): the tracked one when fresh, else a new fix. Never
  /// asks for permission; null when not allowed or no fix within 10 s.
  Future<Position?> currentPosition() async {
    final last = _lastPosition;
    if (last != null &&
        DateTime.now().difference(last.timestamp) <
            const Duration(minutes: 2)) {
      return last;
    }
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        access.value = LocationAccess.serviceDisabled;
        return null;
      }
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        access.value = permission == LocationPermission.deniedForever
            ? LocationAccess.deniedForever
            : LocationAccess.denied;
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      loggerError('Getting the current position failed: $e');
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _positionSub?.cancel();
    _positionSub = null;
    _lastPosition = null;
    isTracking.value = false;
  }

  Future<void> _send() async {
    final position = _lastPosition;
    if (position == null || _sending) return;
    _sending = true;
    try {
      await _api.updateLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } finally {
      _sending = false;
    }
  }

  LocationSettings _settings() {
    if (Platform.isAndroid) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        intervalDuration: const Duration(seconds: 10),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: SessionManager.isFreelance
              ? 'بنبعت موقعك'
              : 'بنبعت موقعك للعميل',
          notificationText: SessionManager.isFreelance
              ? 'طول ما انت متاح أو معاك طلبات، بيوصلك الطلبات القريبة منك والعميل بيتابعك'
              : 'طول ما انت متاح أو معاك طلبات، العميل بيتابع مكانك على الخريطة',
          notificationChannelName: 'موقع المندوب',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    if (Platform.isIOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: 0,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    }
    return const LocationSettings(accuracy: LocationAccuracy.high);
  }

  Future<bool> _explain(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.location_on, size: 40, color: Colors.green),
        title: const Text('محتاجين نعرف موقعك'),
        content: Text(
          'طول ما انت "متاح للشغل" أو معاك طلبات، التطبيق بيبعت موقعك كل 30 ثانية '
          '${SessionManager.isFreelance ? 'عشان توصلك الطلبات القريبة منك والعميل يتابع الطلب على الخريطة.' : 'عشان العميل يتابع الطلب على الخريطة.'}\n\n'
          'التطبيق هيفضل يبعت الموقع حتى لو قفلته أو فتحت تطبيق تاني، '
          'وهيظهر إشعار ثابت يعرّفك إن الموقع شغال. '
          'أول ما تقفل "متاح للشغل" ومايبقاش معاك طلبات، بيقف خالص.',
          textAlign: TextAlign.start,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('مش دلوقتي'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('تمام، كمّل'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
