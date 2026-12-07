import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/avatar_helper.dart';
import '../widgets/profile_guard.dart';
import 'dashboard_screen.dart';
import 'edit_profile_screen.dart';
import 'info_layanan_screen.dart';
import 'jam_operasional_screen.dart';
import 'language_selection_screen.dart';
import 'login_screen.dart';
import 'notification_settings_screen.dart';
import 'pesan_laundry_screen.dart';
import 'pusat_bantuan_screen.dart';
import 'riwayat_pesanan_screen.dart';
import 'welcome_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = '';
  String _username = '';
  String _email = '';
  String _phone = '';
  String _province = 'Jawa Timur';
  String _city = 'Kota Malang';
  String _address = '';
  String _addressDetail = '';
  String? _avatarUrl;
  double _latitude = -7.9826;
  double _longitude = 112.6308;
  String _language = LanguageService.instance.currentLanguage;
  Map<String, bool> _notificationSettings = {};

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    AuthService.instance.addListener(_loadUserProfile);
    if (AuthService.instance.isLoggedIn) {
      AuthService.instance.fetchProfile();
    }
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_loadUserProfile);
    super.dispose();
  }

  void _loadUserProfile() {
    final user = AuthService.instance.currentUser;
    if (user != null) {
      setState(() {
        if (user['name'] != null && (user['name'] as String).isNotEmpty) {
          _name = user['name'] as String;
        }
        if (user['username'] != null && (user['username'] as String).isNotEmpty) {
          _username = user['username'] as String;
        }
        if (user['email'] != null && (user['email'] as String).isNotEmpty) {
          _email = user['email'] as String;
        }
        if (user['phone'] != null && (user['phone'] as String).isNotEmpty) {
          _phone = user['phone'] as String;
        }
        if (user['province'] != null && (user['province'] as String).isNotEmpty) {
          _province = user['province'] as String;
        }
        if (user['city'] != null && (user['city'] as String).isNotEmpty) {
          _city = user['city'] as String;
        }
        if (user['address'] != null && (user['address'] as String).isNotEmpty) {
          _address = user['address'] as String;
        }
        if (user['address_detail'] != null && (user['address_detail'] as String).isNotEmpty) {
          _addressDetail = user['address_detail'] as String;
        }
        final rawAvatar = user['avatar_url'];
        _avatarUrl =
            (rawAvatar is String && rawAvatar.isNotEmpty) ? rawAvatar : null;
        if (user['latitude'] != null) {
          _latitude = double.tryParse(user['latitude'].toString()) ?? 0.0;
        }
        if (user['longitude'] != null) {
          _longitude = double.tryParse(user['longitude'].toString()) ?? 0.0;
        }
      });
    }
  }

  void _onBottomNavTap(int index) {
    if (index == 4) return;

    final Widget destination = switch (index) {
      0 => const RiwayatPesananScreen(),
      1 => const InfoLayananScreen(),
      2 => const DashboardScreen(),
      3 => const JamOperasionalScreen(),
      _ => const DashboardScreen(),
    };
    if (index < 0 || index > 3) return;

    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => destination));
  }

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const DashboardScreen()),
      );
    }
  }

  Future<void> _changeAvatar() async {
    final newAvatar = await AvatarHelper.pickProfileImage(context);
    if (newAvatar != null && mounted) {
      setState(() {
        _avatarUrl = newAvatar;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            LanguageService.text(
              'Foto profil berhasil diubah!',
              'Profile photo updated!',
            ),
          ),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _editProfile() async {
    final profile = await Navigator.of(context).push<ProfileFormData>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          name: _name,
          username: _username,
          email: _email,
          phone: _phone,
          province: _province,
          city: _city,
          address: _address,
          addressDetail: _addressDetail,
          latitude: _latitude,
          longitude: _longitude,
        ),
      ),
    );

    if (profile != null && mounted) {
      setState(() {
        _name = profile.name;
        _username = profile.username;
        _email = profile.email;
        _phone = profile.phone;
        _province = profile.province;
        _city = profile.city;
        _address = profile.address;
        _addressDetail = profile.addressDetail;
        _latitude = profile.latitude;
        _longitude = profile.longitude;
      });

      // Simpan ke auth service / backend
      final result = await AuthService.instance.updateProfile(
        name: profile.name,
        username: profile.username,
        email: profile.email,
        phone: profile.phone,
        province: profile.province,
        city: profile.city,
        address: profile.address,
        addressDetail: profile.addressDetail,
        latitude: profile.latitude,
        longitude: profile.longitude,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.success
                  ? LanguageService.text(
                      'Profil dan titik lokasi berhasil diperbarui.',
                      'Profile and location pin updated.',
                    )
                  : result.message,
            ),
            backgroundColor: result.success ? AppColors.primary : Colors.redAccent,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _chooseLanguage() async {
    final language = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => LanguageSelectionScreen(selectedLanguage: _language),
      ),
    );

    if (language != null && mounted) {
      setState(() => _language = language);
    }
  }

  void _manageNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationSettingsScreen(
          initialSettings: Map<String, bool>.of(_notificationSettings),
          onSettingsChanged: (settings) {
            if (mounted) {
              setState(
                () => _notificationSettings = Map<String, bool>.of(settings),
              );
            }
          },
        ),
      ),
    );
  }

  void _showLocationInfo() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          LanguageService.text('Sesuaikan Lokasi', 'Adjust Location'),
          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
        ),
        content: Text(
          LanguageService.text(
            'Lokasi penjemputan dapat disesuaikan saat membuat pesanan laundry.',
            'Pickup location can be adjusted when creating a laundry order.',
          ),
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(LanguageService.tr('common_close')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final ok = await ProfileGuardHelper.ensureProfileComplete(context);
              if (!ok || !mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PesanLaundryScreen(),
                ),
              );
            },
            child: Text(LanguageService.text('Buat Pesanan', 'Create Order')),
          ),
        ],
      ),
    );
  }

  void _showAccountOptions() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          LanguageService.text('Akun', 'Account'),
          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
        ),
        content: Text(
          LanguageService.text(
            'Masuk dengan akun lain atau tambahkan akun untuk melanjutkan.',
            'Sign in with another account or add an account to continue.',
          ),
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(LanguageService.tr('common_cancel')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
              );
            },
            child: Text(LanguageService.text('Tambah Akun', 'Add Account')),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          LanguageService.tr('prof_logout'),
          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
        ),
        content: Text(
          LanguageService.tr('prof_logout_dialog_msg'),
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(LanguageService.tr('prof_logout_cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(LanguageService.text('Keluar', 'Log Out')),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      await AuthService.instance.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
        (route) => false,
      );
    }
  }

  void _showAboutDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/logo_circle.png',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'SCA Smart Laundry',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          LanguageService.text(
            'Layanan laundry digital modern untuk pesan cuci kiloan & satuan, antar-jemput kurir real-time, serta pembayaran praktis melalui QRIS, E-Wallet, atau Tunai.\n\nVersi 1.0.0',
            'Modern digital laundry platform for kilo & unit wash orders, real-time courier pickup/delivery tracking, and seamless QRIS, E-Wallet, or Cash payments.\n\nVersion 1.0.0',
          ),
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12.5,
            height: 1.5,
            color: AppColors.textDark,
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              LanguageService.tr('common_close'),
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
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final isEn = LanguageService.instance.isEnglish;
        if (!AuthService.instance.isLoggedIn) {
          return _buildGuestProfileScaffold(isEn);
        }
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                  child: SizedBox(
                    height: 44,
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _goBack,
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primary,
                          ),
                          tooltip: LanguageService.tr('common_back'),
                        ),
                        Expanded(
                          child: Text(
                            LanguageService.tr('prof_header'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                    child: Column(
                      children: [
                        _buildProfileHeader(),
                        const SizedBox(height: 12),
                        _buildMenuCard([
                          _ProfileMenuItem(
                            icon: Icons.badge_outlined,
                            label: LanguageService.tr('prof_edit'),
                            onTap: _editProfile,
                          ),
                          _ProfileMenuItem(
                            icon: Icons.location_on_outlined,
                            label: LanguageService.text(
                              'Sesuaikan Lokasi',
                              'Adjust Location',
                            ),
                            onTap: _showLocationInfo,
                          ),
                          _ProfileMenuItem(
                            icon: Icons.translate_rounded,
                            label: LanguageService.tr('prof_language'),
                            onTap: _chooseLanguage,
                            trailingLabel: isEn ? 'EN' : 'ID',
                          ),
                        ]),
                        const SizedBox(height: 10),
                        _buildMenuCard([
                          _ProfileMenuItem(
                            icon: Icons.notifications_none_rounded,
                            label: LanguageService.tr('prof_notification'),
                            onTap: _manageNotifications,
                          ),
                          _ProfileMenuItem(
                            icon: Icons.history_rounded,
                            label: LanguageService.tr('hist_title'),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const RiwayatPesananScreen(),
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        _buildMenuCard([
                          _ProfileMenuItem(
                            icon: Icons.person_add_alt_1_rounded,
                            label: LanguageService.text(
                              'Ganti Akun atau Tambah akun',
                              'Switch or Add Account',
                            ),
                            onTap: _showAccountOptions,
                          ),
                          if (AuthService.instance.isLoggedIn)
                            _ProfileMenuItem(
                              icon: Icons.logout_rounded,
                              label: LanguageService.text('Keluar', 'Log Out'),
                              onTap: _confirmLogout,
                              isDestructive: true,
                            )
                          else
                            _ProfileMenuItem(
                              icon: Icons.login_rounded,
                              label: LanguageService.text(
                                'Masuk Akun',
                                'Sign In',
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const LoginScreen(
                                      returnOnSuccess: true,
                                    ),
                                  ),
                                );
                              },
                            ),
                        ]),
                      ],
                    ),
                  ),
                ),
                AppBottomNavBar(
                  currentIndex: 4,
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

  Widget _buildGuestProfileScaffold(bool isEn) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Top Royal Blue Gradient Banner with subtle motif
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryLight,
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _GuestHeaderBackdropPainter()),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
                    child: Column(
                      children: [
                        Text(
                          isEn
                              ? 'Join us for even more\nbenefits'
                              : 'Bergabunglah untuk keuntungan yang\nlebih banyak',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.32,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton(
                            key: const Key('guest-profile-login-button'),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const LoginScreen(
                                    returnOnSuccess: true,
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primary,
                              elevation: 2,
                              shadowColor: Colors.black.withValues(alpha: 0.14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              isEn ? 'SIGN IN' : 'MASUK',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Menu List + Footer
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  const SizedBox(height: 6),
                  _buildGuestMenuItem(
                    icon: Icons.help_rounded,
                    label: LanguageService.tr('prof_help'),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PusatBantuanScreen(),
                        ),
                      );
                    },
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ),
                  _buildGuestMenuItem(
                    icon: Icons.info_rounded,
                    label: isEn
                        ? 'About SCA Smart Laundry'
                        : 'Tentang SCA Smart Laundry',
                    onTap: _showAboutDialog,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ),
                  _buildGuestMenuItem(
                    icon: Icons.translate_rounded,
                    label: LanguageService.tr('prof_language'),
                    onTap: () {
                      LanguageService.instance.setLanguage(
                        isEn
                            ? LanguageService.indonesian
                            : LanguageService.english,
                      );
                    },
                    trailing: _GuestLanguageSwitch(isEnglish: isEn),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ),
                  const SizedBox(height: 44),
                  Text(
                    isEn ? 'Version 1.0.0' : 'Versi 1.0.0',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Copyright © 2026 SCA Smart Laundry',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Bottom Navigation Bar
          AppBottomNavBar(
            currentIndex: 4,
            isBeranda: false,
            onItemSelected: _onBottomNavTap,
          ),
        ],
      ),
    );
  }

  Widget _buildGuestMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: Row(
          children: [
            Icon(icon, size: 22, color: const Color(0xFF475569)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Color(0xFF475569),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return SizedBox(
      height: 178,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: 0,
            left: -18,
            right: -18,
            height: 104,
            child: CustomPaint(painter: _ProfileWavePainter()),
          ),
          Positioned(
            top: 15,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  onTap: _changeAvatar,
                  child: Container(
                    key: const Key('profile-avatar'),
                    width: 82,
                    height: 82,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE9EAF8),
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: ClipOval(
                      child: AvatarHelper.buildAvatarWidget(
                        avatarSource: _avatarUrl,
                        size: 76,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -1,
                  bottom: 1,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: _changeAvatar,
                      customBorder: const CircleBorder(),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.edit_rounded,
                          size: 15,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 104,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  _name.isNotEmpty
                      ? _name
                      : (AuthService.instance.isLoggedIn
                            ? LanguageService.text('Pengguna', 'Customer')
                            : LanguageService.text('Tamu', 'Guest')),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: !AuthService.instance.isLoggedIn &&
                            _email.isEmpty &&
                            _phone.isEmpty
                        ? Text(
                            LanguageService.text(
                              'Mode Jelajah • Ketuk Masuk untuk memesan',
                              'Browse Mode • Sign In to place orders',
                            ),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9.5,
                              color: AppColors.primary,
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _email.isNotEmpty ? _email : '-',
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 9.5,
                                  color: AppColors.primary,
                                ),
                              ),
                              const Text(
                                ' | ',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 9.5,
                                  color: AppColors.primary,
                                ),
                              ),
                              Text(
                                _phone.isNotEmpty
                                    ? _phone
                                    : LanguageService.text('Belum diisi', 'Not set'),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 9.5,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(List<_ProfileMenuItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE7E8ED)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _buildMenuRow(items[index]),
            if (index < items.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Divider(height: 1, color: Color(0xFFF0F1F4)),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuRow(_ProfileMenuItem item) {
    final color = item.isDestructive
        ? const Color(0xFFE53935)
        : AppColors.primary;

    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 36,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(item.icon, size: 16, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
              if (item.trailingLabel != null) ...[
                Text(
                  item.trailingLabel!,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: item.isDestructive ? color : AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;
  final String? trailingLabel;

  const _ProfileMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
    this.trailingLabel,
  });
}

class _ProfileWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final band = Path()
      ..moveTo(0, 20)
      ..quadraticBezierTo(size.width * 0.5, 68, size.width, 16)
      ..lineTo(size.width, 31)
      ..quadraticBezierTo(size.width * 0.5, 79, 0, 36)
      ..close();

    canvas.drawPath(band, Paint()..color = const Color(0xFFC9C9EA));
  }

  @override
  bool shouldRepaint(covariant _ProfileWavePainter oldDelegate) => false;
}

class _GuestLanguageSwitch extends StatelessWidget {
  const _GuestLanguageSwitch({required this.isEnglish});

  final bool isEnglish;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      key: const Key('guest-profile-lang-switch'),
      duration: const Duration(milliseconds: 220),
      width: 56,
      height: 28,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment:
                isEnglish ? Alignment.centerRight : Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                isEnglish ? 'EN' : 'ID',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment:
                isEnglish ? Alignment.centerLeft : Alignment.centerRight,
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestHeaderBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final silhouettePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08);
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // Subtle laundry/skyline motif at bottom edge of header banner
    final horizonY = size.height;
    final rects = [
      Rect.fromLTWH(size.width * 0.04, horizonY - 58, 28, 58),
      Rect.fromLTWH(size.width * 0.14, horizonY - 82, 34, 82),
      Rect.fromLTWH(size.width * 0.30, horizonY - 48, 40, 48),
      Rect.fromLTWH(size.width * 0.56, horizonY - 72, 32, 72),
      Rect.fromLTWH(size.width * 0.72, horizonY - 90, 38, 90),
      Rect.fromLTWH(size.width * 0.88, horizonY - 54, 30, 54),
    ];
    for (final r in rects) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        silhouettePaint,
      );
    }

    // Floating soap bubble rings
    canvas.drawCircle(
      Offset(size.width * 0.18, size.height * 0.32),
      26,
      linePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.86, size.height * 0.28),
      34,
      linePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.74, size.height * 0.62),
      14,
      silhouettePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GuestHeaderBackdropPainter oldDelegate) =>
      false;
}
