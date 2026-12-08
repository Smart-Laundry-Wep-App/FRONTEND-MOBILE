import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../services/language_service.dart';
import '../services/system_notification_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  final Map<String, bool> initialSettings;
  final ValueChanged<Map<String, bool>> onSettingsChanged;

  const NotificationSettingsScreen({
    super.key,
    required this.initialSettings,
    required this.onSettingsChanged,
  });

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  bool _systemPermissionGranted = false;
  bool _checkingPermission = true;
  static const Map<String, bool> _defaultSettings = {
    'Notifikasi Umum': true,
    'Suara': false,
    'Getar': true,
    'Pembaruan Aplikasi': true,
    'Pengingat Tagihan': true,
    'Promosi': true,
    'Diskon Tersedia': true,
    'Permintaan Pembayaran': true,
    'Layanan Baru Tersedia': true,
    'Tips Baru Tersedia': true,
  };

  static const List<_NotificationGroupData> _groups = [
    _NotificationGroupData('Umum', ['Notifikasi Umum', 'Suara', 'Getar']),
    _NotificationGroupData('Pembaruan Sistem dan Layanan', [
      'Pembaruan Aplikasi',
      'Pengingat Tagihan',
      'Promosi',
      'Diskon Tersedia',
      'Permintaan Pembayaran',
    ]),
    _NotificationGroupData('Lainnya', [
      'Layanan Baru Tersedia',
      'Tips Baru Tersedia',
    ]),
  ];

  late final Map<String, bool> _settings = {
    ..._defaultSettings,
    ...widget.initialSettings,
  };

  static const Map<String, String> _enLabels = {
    'Umum': 'General',
    'Pembaruan Sistem dan Layanan': 'System & Service Updates',
    'Lainnya': 'Others',
    'Notifikasi Umum': 'General Notifications',
    'Suara': 'Sound',
    'Getar': 'Vibrate',
    'Pembaruan Aplikasi': 'App Updates',
    'Pengingat Tagihan': 'Billing Reminders',
    'Promosi': 'Promotions',
    'Diskon Tersedia': 'Discounts Available',
    'Permintaan Pembayaran': 'Payment Requests',
    'Layanan Baru Tersedia': 'New Services Available',
    'Tips Baru Tersedia': 'New Tips Available',
  };

  String _displayText(String key) {
    if (!LanguageService.instance.isEnglish) return key;
    return _enLabels[key] ?? key;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshSystemPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshSystemPermission();
    }
  }

  Future<void> _refreshSystemPermission() async {
    final granted =
        await SystemNotificationService.instance.isPermissionGranted();
    if (mounted) {
      setState(() {
        _systemPermissionGranted = granted;
        _checkingPermission = false;
      });
    }
  }

  Future<void> _requestSystemPermission() async {
    final granted = await SystemNotificationService.instance.requestPermission();
    if (!granted) {
      await SystemNotificationService.instance.openSystemNotificationSettings();
    }
    await _refreshSystemPermission();
  }

  Future<void> _updateSetting(String label, bool value) async {
    setState(() => _settings[label] = value);
    widget.onSettingsChanged(Map<String, bool>.of(_settings));
    if (label == 'Notifikasi Umum' && value) {
      await _requestSystemPermission();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                  child: Row(
                    children: [
                      Material(
                        color: AppColors.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          key: const Key('notification-back'),
                          onTap: () => Navigator.pop(context),
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          LanguageService.tr('notif_title'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 38),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: Column(
                      children: [
                        _buildSystemPermissionCard(),
                        const SizedBox(height: 12),
                        for (var index = 0; index < _groups.length; index++) ...[
                          _buildGroup(_groups[index]),
                          if (index < _groups.length - 1)
                            const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSystemPermissionCard() {
    final granted = _systemPermissionGranted;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: granted
            ? const Color(0xFFF0FDF4)
            : AppColors.inputFill,
        border: Border.all(
          color: granted
              ? const Color(0xFF86EFAC)
              : const Color(0xFF8993FF),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: granted
                  ? const Color(0xFFDCFCE7)
                  : AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              granted
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_outlined,
              size: 18,
              color: granted ? const Color(0xFF15803D) : AppColors.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LanguageService.text(
                    'Akses Notifikasi Sistem HP',
                    'Device System Notifications',
                  ),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  _checkingPermission
                      ? LanguageService.text('Memeriksa izin...', 'Checking permission...')
                      : granted
                          ? LanguageService.text(
                              'Diizinkan — Notifikasi akan muncul di bar HP.',
                              'Allowed — Notifications appear in device tray.',
                            )
                          : LanguageService.text(
                              'Belum diizinkan — Ketuk untuk mengizinkan akses.',
                              'Not allowed — Tap to grant system access.',
                            ),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: const Key('system-notif-permission-btn'),
            onPressed: _requestSystemPermission,
            style: TextButton.styleFrom(
              backgroundColor:
                  granted ? Colors.white : AppColors.primary,
              foregroundColor:
                  granted ? const Color(0xFF15803D) : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: granted
                    ? const BorderSide(color: Color(0xFF86EFAC))
                    : BorderSide.none,
              ),
            ),
            child: Text(
              granted
                  ? LanguageService.text('Atur', 'Settings')
                  : LanguageService.text('Izinkan', 'Allow'),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroup(_NotificationGroupData group) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 7, 9, 6),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF8993FF), width: 1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              _displayText(group.title),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
          ),
          for (final label in group.options)
            _buildOption(label, _settings[label] ?? false),
        ],
      ),
    );
  }

  Widget _buildOption(String label, bool isEnabled) {
    final displayLabel = _displayText(label);
    return SizedBox(
      height: 26,
      child: Row(
        children: [
          Expanded(
            child: Text(
              displayLabel,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 9.5,
                color: Colors.black,
              ),
            ),
          ),
          Semantics(
            key: Key('notification-switch-$label'),
            button: true,
            toggled: isEnabled,
            label: displayLabel,
            value: isEnabled
                ? LanguageService.text('Aktif', 'On')
                : LanguageService.text('Nonaktif', 'Off'),
            onTap: () => _updateSetting(label, !isEnabled),
            child: GestureDetector(
              onTap: () => _updateSetting(label, !isEnabled),
              child: SizedBox(
                width: 33,
                height: 19,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isEnabled
                        ? AppColors.primary
                        : const Color(0xFFD4D4D4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 150),
                    alignment: isEnabled
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: 13,
                      height: 13,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationGroupData {
  final String title;
  final List<String> options;

  const _NotificationGroupData(this.title, this.options);
}
