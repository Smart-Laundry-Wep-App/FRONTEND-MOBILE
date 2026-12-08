import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/colors.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'language_service.dart';
import 'system_notification_service.dart';

class NotificationPopupService extends ChangeNotifier {
  NotificationPopupService._();

  static final NotificationPopupService instance = NotificationPopupService._();

  List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;
  bool _isShowingPopup = false;

  List<Map<String, dynamic>> get notifications => _notifications;
  int get unreadCount => _unreadCount;

  String _seenStorageKey(String userId) => 'sca_seen_notif_ids_$userId';

  bool get _notificationsEnabled {
    final settings = AuthService.instance.currentUser?['notification_settings'];
    if (settings is Map && settings.containsKey('Notifikasi Umum')) {
      return settings['Notifikasi Umum'] != false;
    }
    return true;
  }

  bool get _soundEnabled {
    final settings = AuthService.instance.currentUser?['notification_settings'];
    if (settings is Map && settings.containsKey('Suara')) {
      return settings['Suara'] == true;
    }
    return true;
  }

  bool get _vibrateEnabled {
    final settings = AuthService.instance.currentUser?['notification_settings'];
    if (settings is Map && settings.containsKey('Getar')) {
      return settings['Getar'] != false;
    }
    return true;
  }

  Future<Set<String>> _loadSeenIds(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_seenStorageKey(userId)) ?? const <String>[];
    return raw.toSet();
  }

  Future<void> _saveSeenIds(String userId, Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_seenStorageKey(userId), ids.toList());
  }

  Future<void> checkAndPopupNotifications(
    BuildContext context, {
    VoidCallback? onViewOrders,
  }) async {
    if (!AuthService.instance.isLoggedIn || !await ApiService.instance.hasSession) {
      if (_notifications.isNotEmpty || _unreadCount != 0) {
        _notifications = [];
        _unreadCount = 0;
        notifyListeners();
      }
      return;
    }

    final userId = '${AuthService.instance.currentUser?['id'] ?? 'user'}';

    try {
      final list = await ApiService.instance.fetchMyNotifications();
      _notifications = list;
      final seenIds = await _loadSeenIds(userId);
      final unseen = list
          .where((n) => '${n['id'] ?? ''}'.isNotEmpty && !seenIds.contains('${n['id']}'))
          .toList();
      _unreadCount = unseen.length;
      notifyListeners();

      if (unseen.isEmpty || !_notificationsEnabled || _isShowingPopup || !context.mounted) {
        return;
      }

      // Tampilkan notifikasi sistem HP + dialog popup untuk notifikasi baru
      for (final item in unseen.take(3)) {
        final rawId = '${item['id'] ?? ''}';
        final notifIntId = rawId.hashCode & 0x7fffffff;
        await SystemNotificationService.instance.showSystemNotification(
          id: notifIntId,
          title: '${item['title'] ?? 'SCA Smart Laundry'}',
          body: '${item['message'] ?? ''}',
          playSound: _soundEnabled,
          vibrate: _vibrateEnabled,
        );
      }

      final latest = unseen.first;
      for (final item in unseen) {
        final nid = '${item['id'] ?? ''}';
        if (nid.isNotEmpty) seenIds.add(nid);
      }
      await _saveSeenIds(userId, seenIds);
      _unreadCount = 0;
      notifyListeners();

      if (!context.mounted) return;
      await showNotificationPopup(context, latest, onViewOrders: onViewOrders);
    } catch (_) {
      // Abaikan kegagalan jaringan sementara saat polling background
    }
  }

  Future<void> markAllRead() async {
    final userId = '${AuthService.instance.currentUser?['id'] ?? 'user'}';
    final seenIds = await _loadSeenIds(userId);
    for (final item in _notifications) {
      final nid = '${item['id'] ?? ''}';
      if (nid.isNotEmpty) seenIds.add(nid);
    }
    await _saveSeenIds(userId, seenIds);
    _unreadCount = 0;
    notifyListeners();
  }

  Future<void> showNotificationPopup(
    BuildContext context,
    Map<String, dynamic> notif, {
    VoidCallback? onViewOrders,
  }) async {
    if (_isShowingPopup || !context.mounted) return;
    _isShowingPopup = true;

    final title = '${notif['title'] ?? 'Notifikasi Baru'}';
    final message = '${notif['message'] ?? ''}';
    final orderId = '${notif['orderId'] ?? ''}'.trim();
    final showOrderAction = orderId.isNotEmpty && orderId != 'ALL' && onViewOrders != null;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LanguageService.text('Notifikasi Admin', 'Admin Notification'),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (orderId.isNotEmpty && orderId != 'ALL')
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Order #$orderId',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              Text(
                message,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: AppColors.textDark,
                  height: 1.45,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(
                LanguageService.text('Tutup', 'Close'),
                style: const TextStyle(fontFamily: 'Poppins'),
              ),
            ),
            if (showOrderAction)
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () {
                  Navigator.pop(dialogCtx);
                  onViewOrders();
                },
                child: Text(
                  LanguageService.text('Lihat Pesanan', 'View Order'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      );
    } finally {
      _isShowingPopup = false;
    }
  }
}
