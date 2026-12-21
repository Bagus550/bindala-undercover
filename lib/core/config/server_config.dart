import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ServerConfig {
  static const String _prefKey = 'bindala_undercover_server_url_v1';

  static const String _envUrl = String.fromEnvironment('SERVER_URL');

  static String get defaultUrl {
    if (_envUrl.trim().isNotEmpty) {
      return normalizeUrl(_envUrl);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // Android emulator alias ke localhost komputer host.
      return 'http://10.0.2.2:4000';
    }
    return 'http://localhost:4000';
  }

  static String normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultUrl;
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  static Future<String> loadUrl() async {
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
