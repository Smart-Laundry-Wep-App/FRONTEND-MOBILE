import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String _prefKeyBaseUrl = 'sca_backend_base_url';
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _releaseDefaultBaseUrl =
      'https://sca-laundry-api-production.up.railway.app/api';

  // Default fallback URL based on active platform & build mode
  static String get defaultBaseUrl {
    if (_envBaseUrl.trim().isNotEmpty) {
      return _envBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (kReleaseMode) {
      return _releaseDefaultBaseUrl;
    }
    if (kIsWeb) {
      return 'http://127.0.0.1:5000/api';
    }
    try {
      if (Platform.isAndroid) {
        // 10.0.2.2 adalah alias khusus menuju localhost host PC pada Android Emulator (debug only)
        return 'http://10.0.2.2:5000/api';
      }
    } catch (_) {}
    return 'http://127.0.0.1:5000/api';
  }

  static bool _isLocalDevUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('localhost') ||
        lower.contains('127.0.0.1') ||
        lower.contains('10.0.2.2');
  }

  static String _baseUrl = defaultBaseUrl;

  static String get baseUrl => _baseUrl;

  static String get serverRootUrl =>
      _baseUrl.replaceFirst(RegExp(r'/api/?$'), '');

  /// Inisialisasi konfigurasi saat aplikasi mulai
  static Future<void> init() async {
    if (_envBaseUrl.trim().isNotEmpty) {
      _baseUrl = _envBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
      return;
    }
    if (kReleaseMode) {
      _baseUrl = _releaseDefaultBaseUrl;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKeyBaseUrl);
    if (saved != null && saved.trim().isNotEmpty && !(kReleaseMode && _isLocalDevUrl(saved))) {
      _baseUrl = saved.trim();
    } else {
      _baseUrl = defaultBaseUrl;
    }
  }

  /// Memperbarui baseUrl (misal ke IP LAN PC saat testing di physical device)
  static Future<void> setBaseUrl(String newUrl) async {
    final cleaned = newUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (kReleaseMode && _isLocalDevUrl(cleaned)) return;
    _baseUrl = cleaned;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyBaseUrl, _baseUrl);
  }

  /// Reset ke default
  static Future<void> resetBaseUrl() async {
    _baseUrl = defaultBaseUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKeyBaseUrl);
  }
}
