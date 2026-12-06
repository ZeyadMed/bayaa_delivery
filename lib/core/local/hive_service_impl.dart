import 'package:hive_flutter/hive_flutter.dart';

import 'app_prefs.dart';

part 'paginted_cache_interface.dart';

part 'token_cache_interface.dart';

class HiveServiceImpl implements ITokenCache {
  static const String tokenBoxName = 'token_box';
  static Box<String>? _tokenBox;
  static const String accessTokenKey = 'access_token';
  HiveServiceImpl._();

  static final HiveServiceImpl instance = HiveServiceImpl._();

  static Future<void> init() async {
    await Hive.initFlutter();

    _tokenBox = await Hive.openBox<String>(tokenBoxName);
    await AppPrefs.init();
  }

  // ---------------------- Token ----------------------
  @override
  Future<void> saveAccessToken(String token) async {
    await _tokenBox?.put(accessTokenKey, token);
  }

  @override
  String? getAccessToken() {
    return _tokenBox?.get(accessTokenKey);
  }

  @override
  Future<void> clearAccessToken() async {
    await _tokenBox?.delete(accessTokenKey);
  }

  // ------------------- Paginated Cache ---------------------
  Future<void> _cachePage<T>(List<T> items, {required String cacheKey}) async {
    final box = await Hive.openBox<T>(cacheKey);
    await box.putAll(items.asMap());
  }

  // Generic retrieval method
  Future<List<T>> _getCachedPage<T>({required String cacheKey}) async {
    final box = await Hive.openBox<T>(cacheKey);
    return box.values.toList();
  }

  // Generic clear method
  Future<void> _clearCachedPage<T>({required String cacheKey}) async {
    final box = await Hive.openBox<T>(cacheKey);
    await box.clear();
  }
}
