import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../services/auth_service.dart';
import '../widgets/custom_icons.dart';

/// Social login helper dialog (mengirim ID Token Google / Access Token Facebook
/// yang sudah terverifikasi ke endpoint /api/auth/google atau /api/auth/facebook).
class SocialAuthDialog {
  static Future<AuthResult?> startGoogleAuth(BuildContext context) async {
    return _showSocialDialog(
      context,
      provider: 'Google',
      icon: const GoogleLogo(size: 26),
      brandColor: const Color(0xFF4285F4),
    );
  }

  static Future<AuthResult?> startFacebookAuth(BuildContext context) async {
    return _showSocialDialog(
      context,
      provider: 'Facebook',
      icon: const FacebookLogo(size: 26),
      brandColor: const Color(0xFF1877F2),
    );
  }

  static Future<AuthResult?> _showSocialDialog(
    BuildContext context, {
    required String provider,
    required Widget icon,
    required Color brandColor,
  }) async {
    return showModalBottomSheet<AuthResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SocialInfoSheet(
        provider: provider,
        icon: icon,
        brandColor: brandColor,
      ),
    );
  }
}

class _SocialInfoSheet extends StatelessWidget {
  final String provider;
  final Widget icon;
  final Color brandColor;

  const _SocialInfoSheet({
    required this.provider,
    required this.icon,
    required this.brandColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: brandColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(child: icon),
          ),
          const SizedBox(height: 14),
          Text(
            'Login $provider',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Untuk keamanan akun, login $provider memerlukan verifikasi token OAuth resmi melalui Google Sign-In SDK / Meta SDK yang terdaftar pada build rilis.\n\nSilakan masuk menggunakan Email / Username dan Password Anda.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              color: AppColors.textMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Mengerti',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
