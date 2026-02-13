import 'package:shared_preferences/shared_preferences.dart';

const String _keyJwt = 'auth_jwt';
const String _keyRefreshToken = 'auth_refresh_token';
const String _keyUserId = 'auth_user_id';

/// Хранение JWT и RT в SharedPreferences.
class AuthStorage {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static Future<void> saveTokens(String jwt, String refreshToken) async {
    await init();
    await _prefs!.setString(_keyJwt, jwt);
    await _prefs!.setString(_keyRefreshToken, refreshToken);
  }

  static Future<void> saveUserId(String userId) async {
    await init();
    await _prefs!.setString(_keyUserId, userId);
  }

  static Future<String?> getJwt() async {
    await init();
    return _prefs!.getString(_keyJwt);
  }

  static Future<String?> getRefreshToken() async {
    await init();
    return _prefs!.getString(_keyRefreshToken);
  }

  static Future<String?> getUserId() async {
    await init();
    return _prefs!.getString(_keyUserId);
  }

  static Future<void> clear() async {
    await init();
    await _prefs!.remove(_keyJwt);
    await _prefs!.remove(_keyRefreshToken);
    await _prefs!.remove(_keyUserId);
  }
}
