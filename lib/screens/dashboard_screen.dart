import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../models/laundry_models.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../services/notification_popup_service.dart';
import '../services/system_notification_service.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/custom_icons.dart';
import '../widgets/profile_guard.dart';
import 'info_layanan_screen.dart';
import 'jam_operasional_screen.dart';
import 'login_screen.dart';
import 'gps_tracking_screen.dart';
import 'pusat_bantuan_screen.dart';
import 'pesan_laundry_screen.dart';
import 'promo_screen.dart';
import 'profile_screen.dart';
import 'riwayat_pesanan_screen.dart';
import 'welcome_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  final int _currentNavIndex = 2; // Center / Home Dashboard
  OrderModel? _activeOrder;
  bool _loadingOrder = false;
  Timer? _notificationPollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AuthService.instance.addListener(_onAuthChanged);
    _loadDashboardData();
    _startNotificationPolling();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (AuthService.instance.isLoggedIn) {
          SystemNotificationService.instance.requestPermissionOnce();
        }
        _checkNotificationsPopup();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificationPollTimer?.cancel();
    AuthService.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _loadDashboardData();
      _checkNotificationsPopup();
    }
  }

  void _startNotificationPolling() {
    _notificationPollTimer?.cancel();
    if (!AuthService.instance.isLoggedIn) return;
    _notificationPollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted && AuthService.instance.isLoggedIn) {
        _checkNotificationsPopup();
      }
    });
  }

  Future<void> _checkNotificationsPopup() async {
    await NotificationPopupService.instance.checkAndPopupNotifications(
      context,
      onViewOrders: () {
        if (!mounted) return;
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const RiwayatPesananScreen()))
            .then((_) => _loadDashboardData());
      },
    );
  }

  void _onAuthChanged() {
    if (mounted) {
      setState(() {});
      _startNotificationPolling();
      _loadDashboardData();
      if (AuthService.instance.isLoggedIn) {
        SystemNotificationService.instance.requestPermissionOnce();
      }
      _checkNotificationsPopup();
    }
  }

  Future<void> _loadDashboardData() async {
    if (!await ApiService.instance.hasSession) {
      if (mounted) setState(() => _activeOrder = null);
      return;
    }
    if (mounted) setState(() => _loadingOrder = true);
    try {
      final order = await ApiService.instance.fetchActiveOrderModel();
      if (mounted) {
        setState(() {
          _activeOrder = order;
          _loadingOrder = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingOrder = false);
    }
    if (mounted) {
      _checkNotificationsPopup();
    }
  }

  void _onNavTap(int index) {
    if (index == 1) {
      // 1. Toggle Layanan ke Info Layanan
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const InfoLayananScreen()));
    } else if (index == 2) {
      // Center + Button -> Langsung ke Pesan Laundry
      _navigateToPesanan();
    } else if (index == 3) {
      // 2. Jam Kerja ke Jam Operasional
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const JamOperasionalScreen()));
    } else if (index == 0) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const RiwayatPesananScreen()));
    } else if (index == 4) {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
    }
  }

  void _navigateToPromo() {
    // 3. Promo ke Page Promo
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const PromoScreen()));
  }

  Future<void> _navigateToPesanan() async {
    final canOrder = await ProfileGuardHelper.ensureProfileComplete(context);
    if (!canOrder || !mounted) return;
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const PesanLaundryScreen()))
        .then((_) => _loadDashboardData());
  }

  void _navigateToPusatBantuan() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const PusatBantuanScreen()));
  }

  void _navigateToGpsTracking() {
    final code = _activeOrder?.orderCode;
    if (code == null || code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            LanguageService.text(
              'Belum ada pesanan aktif untuk dilacak.',
              'No active order available to track.',
            ),
          ),
          backgroundColor: AppColors.primary,
        ),
      );
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => GpsTrackingScreen(orderCode: code)))
        .then((_) => _loadDashboardData());
  }

  void _showNotificationsSheet() {
    final items = NotificationPopupService.instance.notifications;
    NotificationPopupService.instance.markAllRead();
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                LanguageService.text('Notifikasi', 'Notifications'),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      LanguageService.text(
                        'Belum ada notifikasi baru dari admin.',
                        'No new notifications from admin yet.',
                      ),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, index) => const Divider(height: 14),
                    itemBuilder: (_, idx) {
                      final n = items[idx];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                          child: const Icon(
                            Icons.notifications_rounded,
                            color: AppColors.primary,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          '${n['title'] ?? 'Notifikasi'}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${n['message'] ?? ''}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        onTap: () {
                          final rootNavigator = Navigator.of(context);
                          Navigator.pop(sheetCtx);
                          NotificationPopupService.instance.showNotificationPopup(
                            context,
                            n,
                            onViewOrders: () {
                              if (!mounted) return;
                              rootNavigator.push(
                                MaterialPageRoute(
                                  builder: (_) => const RiwayatPesananScreen(),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToInfoLayanan() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const InfoLayananScreen()));
  }

  void _onLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          LanguageService.tr('prof_logout'),
          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold),
        ),
        content: Text(
          LanguageService.text(
            'Apakah Anda ingin kembali ke halaman Login?',
            'Do you want to return to the Login page?',
          ),
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              LanguageService.tr('common_cancel'),
              style: const TextStyle(fontFamily: 'Poppins'),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              await AuthService.instance.logout();
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                  (route) => false,
                );
              }
            },
            child: Text(
              LanguageService.text('Keluar', 'Log Out'),
              style: const TextStyle(fontFamily: 'Poppins', color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final media = MediaQuery.of(context);
        final screenWidth = media.size.width;
        final screenHeight = media.size.height;

        // Responsive scaling based on device width & height
        final scale = (screenWidth / 375).clamp(1.0, 1.25);
        final horizontalPadding = (screenWidth * 0.05).clamp(16.0, 24.0);

        // Responsive Quick Action sizes
        final quickActionBoxSize =
            ((screenWidth - (horizontalPadding * 2) - (3 * 12)) / 4).clamp(
              66.0,
              84.0,
            );
        final quickActionIconSize = (26.0 * scale).clamp(26.0, 32.0);
        final quickActionFontSize = (11.0 * scale).clamp(11.0, 13.0);

        // Responsive Service Card sizes
        final serviceCardHeight = (screenWidth * 0.31).clamp(120.0, 150.0);
        final serviceIconSize = (44.0 * scale).clamp(44.0, 54.0);
        final serviceTitleSize = (11.5 * scale).clamp(11.5, 13.5);

        return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar / Header
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: 14.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Left: Logo + SCA Smart Laundry
                  Row(
                    children: [
                      Container(
                        width: (34.0 * scale).clamp(34.0, 42.0),
                        height: (34.0 * scale).clamp(34.0, 42.0),
                        decoration: const BoxDecoration(shape: BoxShape.circle),
                        child: Image.asset(
                          'assets/images/logo_circle.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SCA',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: (12.5 * scale).clamp(12.5, 15.0),
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            'Smart Laundry',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: (12.5 * scale).clamp(12.5, 15.0),
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Right: Bell + Real Customer Name + Profile Avatar
                  Row(
                    children: [
                      ListenableBuilder(
                        listenable: NotificationPopupService.instance,
                        builder: (context, _) {
                          final count = NotificationPopupService.instance.unreadCount;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              IconButton(
                                onPressed: _showNotificationsSheet,
                                tooltip: LanguageService.text('Notifikasi', 'Notifications'),
                                icon: Icon(
                                  Icons.notifications_none_rounded,
                                  color: AppColors.primary,
                                  size: (24.0 * scale).clamp(24.0, 28.0),
                                ),
                              ),
                              if (count > 0)
                                Positioned(
                                  right: 6,
                                  top: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFDC2626),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      count > 9 ? '9+' : '$count',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      InkWell(
                        onTap: AuthService.instance.isLoggedIn
                            ? _onLogout
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(
                                      returnOnSuccess: true,
                                    ),
                                  ),
                                );
                              },
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Row(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    AuthService.instance.isLoggedIn
                                        ? AuthService.instance.displayName
                                        : LanguageService.text('Tamu', 'Guest'),
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: (12.5 * scale).clamp(12.5, 15.0),
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                      height: 1.15,
                                    ),
                                  ),
                                  Text(
                                    AuthService.instance.isLoggedIn
                                        ? AuthService.instance.displayRole
                                        : LanguageService.text(
                                            'Ketuk untuk Masuk',
                                            'Tap to Sign In',
                                          ),
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: (10.5 * scale).clamp(10.5, 12.5),
                                      fontWeight: AuthService.instance.isLoggedIn
                                          ? FontWeight.w400
                                          : FontWeight.w600,
                                      color: AuthService.instance.isLoggedIn
                                          ? AppColors.textMuted
                                          : AppColors.primary,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              // User Avatar Silhouette
                              Container(
                                width: (32.0 * scale).clamp(32.0, 40.0),
                                height: (32.0 * scale).clamp(32.0, 40.0),
                                decoration: BoxDecoration(
                                  color: AuthService.instance.isLoggedIn
                                      ? Colors.transparent
                                      : AppColors.inputFill,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  AuthService.instance.isLoggedIn
                                      ? Icons.person_rounded
                                      : Icons.login_rounded,
                                  size: AuthService.instance.isLoggedIn
                                      ? (32.0 * scale).clamp(32.0, 40.0)
                                      : (18.0 * scale).clamp(18.0, 22.0),
                                  color: AuthService.instance.isLoggedIn
                                      ? AppColors.textDark
                                      : AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadDashboardData,
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 6),

                    // Hero Banner Card
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        vertical: (screenHeight * 0.026).clamp(22.0, 34.0),
                        horizontal: 18.0,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.22),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            LanguageService.text(
                              'Layanan Laundry',
                              'Laundry Services',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: (22.0 * scale).clamp(22.0, 27.0),
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            LanguageService.text(
                              'Bersih, Rapih, Tepat Waktu',
                              'Clean, Neat, On Time',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: (12.5 * scale).clamp(12.5, 15.0),
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withValues(alpha: 0.92),
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: (screenHeight * 0.022).clamp(18.0, 26.0)),

                    // 4 Quick Action Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildQuickActionItem(
                          label: LanguageService.text('Pesanan', 'Order'),
                          icon: Icon(
                            Icons.shopping_cart_outlined,
                            color: AppColors.primary,
                            size: quickActionIconSize,
                          ),
                          onTap: _navigateToPesanan,
                          boxSize: quickActionBoxSize,
                          fontSize: quickActionFontSize,
                        ),
                        // 3. Flow Promo -> Page Promo
                        _buildQuickActionItem(
                          label: LanguageService.tr('dash_quick_promo'),
                          icon: Icon(
                            Icons.percent_rounded,
                            color: AppColors.primary,
                            size: quickActionIconSize,
                          ),
                          onTap: _navigateToPromo,
                          boxSize: quickActionBoxSize,
                          fontSize: quickActionFontSize,
                        ),
                        _buildQuickActionItem(
                          label: LanguageService.text('Tracking', 'Tracking'),
                          icon: TrackingMapIcon(
                            size: quickActionIconSize,
                            color: AppColors.primary,
                          ),
                          onTap: _navigateToGpsTracking,
                          boxSize: quickActionBoxSize,
                          fontSize: quickActionFontSize,
                        ),
                        _buildQuickActionItem(
                          label: LanguageService.text('Hubungi', 'Contact'),
                          icon: Icon(
                            Icons.help_outline_rounded,
                            color: AppColors.primary,
                            size: quickActionIconSize,
                          ),
                          onTap: _navigateToPusatBantuan,
                          boxSize: quickActionBoxSize,
                          fontSize: quickActionFontSize,
                        ),
                      ],
                    ),
                    SizedBox(height: (screenHeight * 0.026).clamp(20.0, 30.0)),

                    // Section: Info Layanan
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.text('Info Layanan', 'Services Info'),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: (16.0 * scale).clamp(16.0, 19.0),
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        GestureDetector(
                          onTap: _navigateToInfoLayanan,
                          child: Text(
                            LanguageService.tr('dash_view_all'),
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: (12.0 * scale).clamp(12.0, 14.0),
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 3 Service Cards (Tapping also opens Info Layanan)
                    Row(
                      children: [
                        Expanded(
                          child: _buildServiceCard(
                            title: LanguageService.text('Cuci Kering', 'Dry Wash'),
                            iconWidget: WashingMachineIcon(
                              size: serviceIconSize,
                              color: AppColors.primary,
                            ),
                            onTap: _navigateToInfoLayanan,
                            cardHeight: serviceCardHeight,
                            fontSize: serviceTitleSize,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildServiceCard(
                            title: LanguageService.text('Cuci Setrika', 'Wash & Iron'),
                            iconWidget: IronIcon(
                              size: serviceIconSize,
                              color: AppColors.primary,
                            ),
                            onTap: _navigateToInfoLayanan,
                            cardHeight: serviceCardHeight,
                            fontSize: serviceTitleSize,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildServiceCard(
                            title: LanguageService.text('Express', 'Express'),
                            iconWidget: TshirtIcon(
                              size: serviceIconSize,
                              color: AppColors.primary,
                            ),
                            onTap: _navigateToInfoLayanan,
                            cardHeight: serviceCardHeight,
                            fontSize: serviceTitleSize,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: (screenHeight * 0.024).clamp(18.0, 26.0)),

                    // Section: Pesanan Aktif / Status Terkini
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.tr('dash_active_orders'),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: (16.0 * scale).clamp(16.0, 19.0),
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        GestureDetector(
                          onTap: _navigateToGpsTracking,
                          child: Text(
                            LanguageService.text('Lacak Status', 'Track Status'),
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: (12.0 * scale).clamp(12.0, 14.0),
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _activeOrder != null ? _navigateToGpsTracking : _navigateToPesanan,
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(
                          (14.0 * scale).clamp(14.0, 18.0),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.cardBorder,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: _loadingOrder && _activeOrder == null
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              )
                            : Row(
                                children: [
                                  Container(
                                    width: (48.0 * scale).clamp(48.0, 56.0),
                                    height: (48.0 * scale).clamp(48.0, 56.0),
                                    decoration: BoxDecoration(
                                      color: AppColors.inputFill,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.local_laundry_service_rounded,
                                        color: AppColors.primary,
                                        size: 26,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              _activeOrder != null
                                                  ? 'Order #${_activeOrder!.orderCode}'
                                                  : LanguageService.text(
                                                      'Belum Ada Pesanan Aktif',
                                                      'No Active Orders',
                                                    ),
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: (12.0 * scale).clamp(
                                                  12.0,
                                                  14.0,
                                                ),
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textDark,
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE8F9EE),
                                                borderRadius: BorderRadius.circular(
                                                  6,
                                                ),
                                              ),
                                              child: Text(
                                                _activeOrder?.status ??
                                                    LanguageService.text('Pesan', 'Order'),
                                                style: const TextStyle(
                                                  fontFamily: 'Poppins',
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF0F7638),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _activeOrder?.summaryText ??
                                              LanguageService.text(
                                                'Tap untuk mulai memesan layanan laundry',
                                                'Tap to start ordering laundry services',
                                              ),
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: (10.5 * scale).clamp(
                                              10.5,
                                              12.0,
                                            ),
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 14,
                                    color: AppColors.textMuted,
                                  ),
                                ],
                              ),
                      ),
                    ),
                    SizedBox(height: (screenHeight * 0.024).clamp(18.0, 26.0)),

                    // Section: Promo Menarik Banner
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.text('Promo Menarik', 'Hot Promos'),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: (16.0 * scale).clamp(16.0, 19.0),
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        GestureDetector(
                          onTap: _navigateToPromo,
                          child: Text(
                            LanguageService.text('Lihat Promo', 'See Promos'),
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: (12.0 * scale).clamp(12.0, 14.0),
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _navigateToPromo,
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(
                          (16.0 * scale).clamp(16.0, 20.0),
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1B22A7), Color(0xFF333CBF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.22),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      LanguageService.text(
                                        'Promo Spesial',
                                        'Special Promo',
                                      ),
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    LanguageService.text(
                                      'Diskon 20% Mahasiswa Baru',
                                      '20% Off for New Students',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: (15.0 * scale).clamp(
                                        15.0,
                                        18.0,
                                      ),
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    LanguageService.text(
                                      'Gunakan kode promo HEMAT20 sekarang!',
                                      'Use promo code HEMAT20 now!',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: (11.0 * scale).clamp(
                                        11.0,
                                        13.0,
                                      ),
                                      color: Colors.white.withValues(
                                        alpha: 0.88,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                LanguageService.text('Klaim', 'Claim'),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              ),
            ),

            // Bottom Navigation Bar
            AppBottomNavBar(
              currentIndex: _currentNavIndex,
              isBeranda: true,
              onItemSelected: _onNavTap,
            ),
          ],
        ),
      ),
    );
      },
    );
  }

  Widget _buildQuickActionItem({
    required String label,
    required Widget icon,
    required VoidCallback onTap,
    double boxSize = 66,
    double fontSize = 11,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: boxSize,
            height: boxSize,
            decoration: BoxDecoration(
              color: AppColors.actionCardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(child: icon),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard({
    required String title,
    required Widget iconWidget,
    required VoidCallback onTap,
    double cardHeight = 120,
    double fontSize = 11.5,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: cardHeight,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iconWidget,
            SizedBox(height: cardHeight * 0.1),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
