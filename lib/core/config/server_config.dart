import 'package:shared_preferences/shared_preferences.dart';

class ServerConfig {
  static const String _prefKey = 'bindala_undercover_server_url_v2';
  static const String defaultUrl = 'https://undercover.bindala.my.id';

  static const String _envUrl = String.fromEnvironment('SERVER_URL');

  static String normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultUrl;
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  static Future<String> loadUrl() async {
    if (_envUrl.trim().isNotEmpty) {
      return normalizeUrl(_envUrl);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved != null && saved.trim().isNotEmpty) {
        return normalizeUrl(saved);
      }
    } catch (_) {}
    return defaultUrl;
  }

  static Future<void> saveUrl(String url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, normalizeUrl(url));
    } catch (_) {}
  }
}
