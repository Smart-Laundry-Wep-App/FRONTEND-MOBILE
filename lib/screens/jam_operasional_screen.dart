import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/colors.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';
import '../widgets/app_bottom_nav_bar.dart';
import 'dashboard_screen.dart';
import 'info_layanan_screen.dart';
import 'profile_screen.dart';
import 'riwayat_pesanan_screen.dart';

class _DayScheduleItem {
  const _DayScheduleItem({
    required this.shortLabel,
    required this.dayName,
    required this.openTime,
    required this.closeTime,
    this.isOpen = true,
  });

  final String shortLabel;
  final String dayName;
  final String openTime;
  final String closeTime;
  final bool isOpen;
}

class JamOperasionalScreen extends StatefulWidget {
  const JamOperasionalScreen({super.key});

  @override
  State<JamOperasionalScreen> createState() => _JamOperasionalScreenState();
}

class _JamOperasionalScreenState extends State<JamOperasionalScreen> {
  static const List<_DayScheduleItem> _defaultSchedule = [
    _DayScheduleItem(shortLabel: 'Sen', dayName: 'Senin', openTime: '06.00', closeTime: '21.00'),
    _DayScheduleItem(shortLabel: 'Sel', dayName: 'Selasa', openTime: '06.00', closeTime: '21.00'),
    _DayScheduleItem(shortLabel: 'Rab', dayName: 'Rabu', openTime: '06.00', closeTime: '21.00'),
    _DayScheduleItem(shortLabel: 'Kam', dayName: 'Kamis', openTime: '06.00', closeTime: '21.00'),
    _DayScheduleItem(shortLabel: 'Jum', dayName: 'Jumat', openTime: '06.00', closeTime: '21.00'),
    _DayScheduleItem(shortLabel: 'Sab', dayName: 'Sabtu', openTime: '06.00', closeTime: '21.00'),
    _DayScheduleItem(shortLabel: 'Min', dayName: 'Minggu', openTime: '06.00', closeTime: '21.00'),
  ];

  late List<_DayScheduleItem> _schedules;
  late int _selectedDayIndex;
  late DateTime _now;
  Timer? _clockTimer;
  bool _simulateClosed = false;

  @override
  void initState() {
    super.initState();
    _schedules = List<_DayScheduleItem>.from(_defaultSchedule);
    _now = DateTime.now();
    _selectedDayIndex = (_now.weekday - 1).clamp(0, 6);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
    _loadHours();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadHours() async {
    try {
      final data = await ApiService.instance.fetchOperatingHours();
      final list = data['schedule_list'];
      if (list is List && list.isNotEmpty && mounted) {
        final updated = List<_DayScheduleItem>.from(_defaultSchedule);
        for (var i = 0; i < list.length && i < updated.length; i++) {
          final row = list[i] as Map;
          final dayName = '${row['day_name'] ?? updated[i].dayName}'.trim();
          final shortLabel = dayName.length >= 3
              ? dayName.substring(0, 3)
              : updated[i].shortLabel;
          updated[i] = _DayScheduleItem(
            shortLabel: shortLabel,
            dayName: dayName,
            openTime: '${row['open_time'] ?? '06.00'}',
            closeTime: '${row['close_time'] ?? '21.00'}',
            isOpen: row['is_open'] != false && row['isOpen'] != false,
          );
        }
        setState(() => _schedules = updated);
      }
    } catch (_) {
      // Tetap gunakan jadwal default jika offline
    }
  }

  int _parseMinutes(String timeStr, {int fallbackMinutes = 360}) {
    final normalized = timeStr.replaceAll('.', ':').trim();
    final parts = normalized.split(':');
    if (parts.length < 2) return fallbackMinutes;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return fallbackMinutes;
    return h * 60 + m;
  }

  bool _isOutletCurrentlyOpen(_DayScheduleItem schedule) {
    if (_simulateClosed || !schedule.isOpen) return false;
    final nowMins = _now.hour * 60 + _now.minute;
    final openMins = _parseMinutes(schedule.openTime, fallbackMinutes: 6 * 60);
    final closeMins = _parseMinutes(schedule.closeTime, fallbackMinutes: 21 * 60);
    return nowMins >= openMins && nowMins < closeMins;
  }

  String _expressCutoffLabel(_DayScheduleItem schedule) {
    final closeMins = _parseMinutes(schedule.closeTime, fallbackMinutes: 21 * 60);
    final cutoffMins = (closeMins - 150).clamp(0, 23 * 60 + 59);
    final h = (cutoffMins ~/ 60).toString().padLeft(2, '0');
    final m = (cutoffMins % 60).toString().padLeft(2, '0');
    return '$h.$m WIB';
  }

  String _formattedLiveTime() {
    final h = _now.hour.toString().padLeft(2, '0');
    final m = _now.minute.toString().padLeft(2, '0');
    final s = _now.second.toString().padLeft(2, '0');
    return '$h:$m:$s WIB';
  }

  Future<void> _shareSchedule(_DayScheduleItem current) async {
    final text =
        'SCA Smart Laundry (${current.dayName}): ${current.openTime} - ${current.closeTime} WIB. Batas terima Express ${_expressCutoffLabel(current)}.';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          LanguageService.text(
            'Info jam operasional disalin ke clipboard.',
            'Operating hours copied to clipboard.',
          ),
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showAllDaysSheet() {
    final todayIdx = (_now.weekday - 1).clamp(0, 6);
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                LanguageService.text(
                  'Jadwal Lengkap Outlet (Senin – Minggu)',
                  'Full Outlet Schedule (Mon – Sun)',
                ),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _schedules.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        i == todayIdx
                            ? '${_schedules[i].dayName} (${LanguageService.text('Hari Ini', 'Today')})'
                            : _schedules[i].dayName,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight:
                              i == todayIdx ? FontWeight.w700 : FontWeight.w500,
                          color: i == todayIdx
                              ? AppColors.primary
                              : AppColors.textDark,
                        ),
                      ),
                      Text(
                        _schedules[i].isOpen
                            ? '${_schedules[i].openTime} – ${_schedules[i].closeTime} WIB'
                            : LanguageService.text('Tutup', 'Closed'),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _schedules[i].isOpen
                              ? AppColors.textDark
                              : const Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _onBottomNavTap(int index) {
    if (index == 3) return;
    if (index == 0) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const RiwayatPesananScreen()),
      );
    } else if (index == 1) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const InfoLayananScreen()),
      );
    } else if (index == 2) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    } else if (index == 4) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ProfileScreen()),
      );
    }
  }

  void _onKembali() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final todayIdx = (_now.weekday - 1).clamp(0, 6);
        final selectedSchedule = _schedules[_selectedDayIndex];
        final isOpenNow = _isOutletCurrentlyOpen(selectedSchedule);
        final isTodaySelected = _selectedDayIndex == todayIdx;

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: SafeArea(
            child: Column(
              children: [
                // Top Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: _onKembali,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEEF2FF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            LanguageService.tr('hours_title'),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _shareSchedule(selectedSchedule),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Icon(
                            Icons.share_outlined,
                            color: AppColors.textDark,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Scrollable Body
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Column(
                      children: [
                        // Main Operational Clock Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              // Top Badges Row
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isOpenNow
                                          ? const Color(0xFFECFDF5)
                                          : const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: isOpenNow
                                            ? const Color(0xFFA7F3D0)
                                            : const Color(0xFFFECACA),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            color: isOpenNow
                                                ? const Color(0xFF16A34A)
                                                : const Color(0xFFDC2626),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          isOpenNow
                                              ? LanguageService.text(
                                                  'Buka Sekarang',
                                                  'Open Now',
                                                )
                                              : LanguageService.text(
                                                  'Tutup Sekarang',
                                                  'Closed Now',
                                                ),
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: isOpenNow
                                                ? const Color(0xFF15803D)
                                                : const Color(0xFFB91C1C),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => setState(
                                      () => _simulateClosed = !_simulateClosed,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.sync_rounded,
                                            size: 13,
                                            color: AppColors.textMuted,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            _simulateClosed
                                                ? LanguageService.text(
                                                    'Reset Status',
                                                    'Reset Status',
                                                  )
                                                : LanguageService.text(
                                                    'Simulasi Tutup',
                                                    'Simulate Closed',
                                                  ),
                                            style: const TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w500,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // Live Analog Clock
                              SizedBox(
                                width: 132,
                                height: 132,
                                child: CustomPaint(
                                  painter: _LiveClockPainter(_now),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Live Digital Time Pill
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F172A),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF60A5FA),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _formattedLiveTime(),
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Inner Schedule Box
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      isTodaySelected
                                          ? '${selectedSchedule.dayName} (${LanguageService.text('Hari Ini', 'Today')})'
                                          : selectedSchedule.dayName,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      selectedSchedule.isOpen
                                          ? '${selectedSchedule.openTime} – ${selectedSchedule.closeTime}'
                                          : LanguageService.text(
                                              'Tutup',
                                              'Closed',
                                            ),
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F172A),
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                    Text(
                                      LanguageService.text(
                                        'Waktu Indonesia Barat (WIB)',
                                        'Western Indonesian Time (WIB)',
                                      ),
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 10.5,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 10),
                                      child: Divider(
                                        height: 1,
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          LanguageService.text(
                                            'Batas Terima Express',
                                            'Express Cutoff',
                                          ),
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 11,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEEF2FF),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            _expressCutoffLabel(
                                              selectedSchedule,
                                            ),
                                            style: const TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // PILIH HARI Header & Chips
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    LanguageService.text(
                                      'PILIH HARI',
                                      'SELECT DAY',
                                    ),
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textMuted,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _showAllDaysSheet,
                                    child: Text(
                                      LanguageService.text(
                                        'Semua Hari',
                                        'All Days',
                                      ),
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: List.generate(_schedules.length, (i) {
                                  final selected = i == _selectedDayIndex;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: i < _schedules.length - 1 ? 5 : 0,
                                      ),
                                      child: InkWell(
                                        onTap: () => setState(
                                          () => _selectedDayIndex = i,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          height: 36,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? AppColors.primary
                                                : const Color(0xFFF8FAFC),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: selected
                                                  ? AppColors.primary
                                                  : const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: Text(
                                            _schedules[i].shortLabel,
                                            style: TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 11,
                                              fontWeight: selected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: selected
                                                  ? Colors.white
                                                  : const Color(0xFF475569),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Catatan Khusus Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF9C3),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.edit_outlined,
                                  color: Color(0xFFCA8A04),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          LanguageService.text(
                                            'Catatan Khusus',
                                            'Special Note',
                                          ),
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            LanguageService.text(
                                              'Info Libur',
                                              'Holiday Info',
                                            ),
                                            style: const TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      LanguageService.text(
                                        'Layanan tetap buka pada hari libur nasional (dengan sedikit penyesuaian jam operasional).',
                                        'Services remain open on national holidays (with slight adjustments to operating hours).',
                                      ),
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                AppBottomNavBar(
                  currentIndex: 3,
                  isBeranda: false,
                  onItemSelected: _onBottomNavTap,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LiveClockPainter extends CustomPainter {
  const _LiveClockPainter(this.time);

  final DateTime time;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Outer soft ring
    final ringPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, radius - 3, ringPaint);

    // Face fill
    final fillPaint = Paint()..color = Colors.white;
    canvas.drawCircle(center, radius - 6, fillPaint);

    // Subtle 12 tick marks
    final tickPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final majorTickPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 12; i++) {
      final angle = (i * 30 - 90) * math.pi / 180;
      final isMajor = i % 3 == 0;
      final outer = radius - 11;
      final inner = outer - (isMajor ? 8 : 5);
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(angle), center.dy + inner * math.sin(angle)),
        Offset(center.dx + outer * math.cos(angle), center.dy + outer * math.sin(angle)),
        isMajor ? majorTickPaint : tickPaint,
      );
    }

    // Hour hand
    final hourAngle =
        (((time.hour % 12) + time.minute / 60.0) * 30 - 90) * math.pi / 180;
    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * 0.42 * math.cos(hourAngle),
        center.dy + radius * 0.42 * math.sin(angleNorm(hourAngle)),
      ),
      Paint()
        ..color = const Color(0xFF1E293B)
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );

    // Minute hand
    final minAngle =
        ((time.minute + time.second / 60.0) * 6 - 90) * math.pi / 180;
    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * 0.62 * math.cos(minAngle),
        center.dy + radius * 0.62 * math.sin(minAngle),
      ),
      Paint()
        ..color = const Color(0xFF1F26A8)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Second hand
    final secAngle = (time.second * 6 - 90) * math.pi / 180;
    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * 0.7 * math.cos(secAngle),
        center.dy + radius * 0.7 * math.sin(secAngle),
      ),
      Paint()
        ..color = const Color(0xFF64748B)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );

    // Center dot
    canvas.drawCircle(center, 4, Paint()..color = const Color(0xFF1F26A8));
  }

  double angleNorm(double rad) => rad;

  @override
  bool shouldRepaint(covariant _LiveClockPainter oldDelegate) =>
      oldDelegate.time.second != time.second ||
      oldDelegate.time.minute != time.minute ||
      oldDelegate.time.hour != time.hour;
}
