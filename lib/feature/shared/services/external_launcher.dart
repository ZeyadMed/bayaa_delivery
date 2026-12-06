import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

import '../../../extensions/context_extension.dart';
import '../../../main.dart';

/// Opens Google Maps navigation and the phone dialer.
abstract final class ExternalLauncher {
  /// Turn-by-turn navigation to ([lat], [lng]): the Google Maps app when
  /// installed (`google.navigation:` on Android, `comgooglemaps:` on iOS),
  /// else Google Maps in the browser.
  static Future<void> navigateTo(double lat, double lng) async {
    final candidates = <Uri>[
      if (Platform.isAndroid) Uri.parse('google.navigation:q=$lat,$lng&mode=d'),
      if (Platform.isIOS)
        Uri.parse('comgooglemaps://?daddr=$lat,$lng&directionsmode=driving'),
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
      ),
      Uri.parse('geo:$lat,$lng?q=$lat,$lng'),
    ];
    for (final uri in candidates) {
      if (await _tryLaunch(uri)) return;
    }
    _showError('مش قادرين نفتح الخرائط على الموبايل ده');
  }

  static Future<void> call(String? phone) async {
    final number = phone?.replaceAll(RegExp(r'[^0-9+]'), '') ?? '';
    if (number.isEmpty) {
      _showError('رقم التليفون مش موجود');
      return;
    }
    if (!await _tryLaunch(Uri(scheme: 'tel', path: number))) {
      _showError('مش قادرين نفتح الاتصال على الموبايل ده');
    }
  }

  static Future<bool> _tryLaunch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static void _showError(String message) =>
      navigatorKey.currentContext?.showErrorMessage(message);
}
