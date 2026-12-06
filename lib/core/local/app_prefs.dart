import 'package:hive_flutter/hive_flutter.dart';

/// The app section the user last chose on the mode selector page.
enum AppMode {
  /// التاجر: the existing wholesale (أوردر) flow.
  merchant,

  /// العميل: the Talabat (طلبات) delivery flow.
  customer,
}

/// Small key/value store (a Hive `Box<String>`) for app-wide preferences
/// and JSON blobs that don't deserve their own Hive adapter.
abstract final class AppPrefs {
  static const String _boxName = 'app_prefs';
  static Box<String>? _box;

  static const String appModeKey = 'app_mode';

  static Future<void> init() async {
    _box = await Hive.openBox<String>(_boxName);
  }

  static String? get(String key) => _box?.get(key);

  static Future<void> set(String key, String value) async {
    await _box?.put(key, value);
  }

  static Future<void> remove(String key) async {
    await _box?.delete(key);
  }

  static AppMode? get appMode {
    final value = get(appModeKey);
    for (final mode in AppMode.values) {
      if (mode.name == value) return mode;
    }
    return null;
  }

  static Future<void> setAppMode(AppMode mode) => set(appModeKey, mode.name);
}
