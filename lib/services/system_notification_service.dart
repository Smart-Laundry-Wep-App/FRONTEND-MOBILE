import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SystemNotificationService {
  SystemNotificationService._();

  static final SystemNotificationService instance =
      SystemNotificationService._();

  static const MethodChannel _channel = MethodChannel(
    'com.scasmartlaundry.app/system_notifications',
  );
  static const String _prefRequestedOnce = 'sca_system_notif_requested_once';

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> isPermissionGranted() async {
    if (!_isAndroid) return true;
    try {
      final result = await _channel.invokeMethod<bool>('checkPermission');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    if (!_isAndroid) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefRequestedOnce, true);
      final granted = await _channel.invokeMethod<bool>('requestPermission');
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Meminta izin notifikasi sistem OS otomatis sekali saat pertama masuk aplikasi.
  Future<bool> requestPermissionOnce() async {
    if (!_isAndroid) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyGranted = await isPermissionGranted();
      if (alreadyGranted) return true;
      final alreadyAsked = prefs.getBool(_prefRequestedOnce) ?? false;
      if (alreadyAsked) return false;
      return await requestPermission();
    } catch (_) {
      return false;
    }
  }

  Future<void> openSystemNotificationSettings() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('openNotificationSettings');
    } catch (_) {}
  }

  Future<bool> showSystemNotification({
    required int id,
    required String title,
    required String body,
    bool playSound = true,
    bool vibrate = true,
  }) async {
    if (!_isAndroid) return false;
    try {
      final shown = await _channel.invokeMethod<bool>('showNotification', {
        'id': id,
        'title': title,
        'body': body,
        'playSound': playSound,
        'vibrate': vibrate,
      });
      return shown ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
