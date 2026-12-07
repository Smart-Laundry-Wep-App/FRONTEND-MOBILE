import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../screens/edit_profile_screen.dart';
import '../screens/login_screen.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';

class ProfileGuardHelper {
  ProfileGuardHelper._();

  /// Memastikan pengguna sudah login dan melengkapi data diri (nama, telepon, alamat)
  /// sebelum memulai pemesanan laundry.
  static Future<bool> ensureProfileComplete(BuildContext context) async {
    final auth = AuthService.instance;
    if (!auth.isLoggedIn) {
      final loggedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => LoginScreen(
            returnOnSuccess: true,
            noticeMessage: LanguageService.text(
              'Silakan masuk terlebih dahulu untuk membuat pesanan laundry.',
              'Please sign in first to place a laundry order.',
            ),
          ),
        ),
      );
      if (loggedIn != true || !auth.isLoggedIn || !context.mounted) {
        return false;
      }
    }

    if (!auth.isProfileComplete) {
      await auth.fetchProfile();
    }

    if (auth.isProfileComplete) {
      return true;
    }

    if (!context.mounted) return false;

    final missing = auth.missingProfileFields.join(', ');
    final shouldEdit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.person_pin_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                LanguageService.text(
                  'Lengkapi Data Diri',
                  'Complete Your Profile',
                ),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          LanguageService.text(
            'Sebelum mulai memesan laundry, Anda wajib melengkapi data diri ($missing) terlebih dahulu agar alamat penjemputan/pengantaran dan kontak valid.',
            'Before placing a laundry order, please complete your profile ($missing) first so your pickup/delivery address and contact details are valid.',
          ),
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              LanguageService.tr('common_cancel'),
              style: const TextStyle(fontFamily: 'Poppins'),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              LanguageService.text('Lengkapi Sekarang', 'Complete Now'),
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

    if (shouldEdit != true || !context.mounted) {
      return false;
    }

    final user = auth.currentUser ?? <String, dynamic>{};
    final resultForm = await Navigator.of(context).push<ProfileFormData>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          name: '${user['name'] ?? ''}',
          username: '${user['username'] ?? ''}',
          email: '${user['email'] ?? ''}',
          phone: '${user['phone'] ?? ''}',
          province: ('${user['province'] ?? ''}').trim().isNotEmpty
              ? '${user['province']}'
              : 'Jawa Timur',
          city: ('${user['city'] ?? ''}').trim().isNotEmpty
              ? '${user['city']}'
              : 'Kota Malang',
          address: '${user['address'] ?? ''}',
          addressDetail: '${user['address_detail'] ?? ''}',
          latitude: double.tryParse('${user['latitude'] ?? ''}') ?? -7.9826,
          longitude: double.tryParse('${user['longitude'] ?? ''}') ?? 112.6308,
        ),
      ),
    );

    if (resultForm == null) {
      return false;
    }

    final updateRes = await auth.updateProfile(
      name: resultForm.name,
      username: resultForm.username,
      email: resultForm.email,
      phone: resultForm.phone,
      province: resultForm.province,
      city: resultForm.city,
      address: resultForm.address,
      addressDetail: resultForm.addressDetail,
      latitude: resultForm.latitude,
      longitude: resultForm.longitude,
    );

    if (!context.mounted) return false;

    if (!updateRes.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(updateRes.message),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
      return false;
    }

    if (!auth.isProfileComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            LanguageService.text(
              'Harap lengkapi Nama, Nomor Telepon, dan Alamat lengkap Anda.',
              'Please fill in your Name, Phone Number, and Full Address.',
            ),
          ),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
      return false;
    }

    return true;
  }
}
