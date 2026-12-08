import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../constants/colors.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../widgets/custom_icons.dart';

const String _kGoogleWebClientId = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
);

/// Social login helper (Google Sign-In SDK resmi + fallback dialog Facebook).
class SocialAuthDialog {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],
    clientId: kIsWeb && _kGoogleWebClientId.isNotEmpty
        ? _kGoogleWebClientId
        : null,
    serverClientId: _kGoogleWebClientId.isNotEmpty
        ? _kGoogleWebClientId
        : null,
  );

  static Future<AuthResult?> startGoogleAuth(BuildContext context) async {
    if (kIsWeb && _kGoogleWebClientId.isEmpty) {
      return _showSocialDialog(
        context,
        provider: 'Google',
        icon: const GoogleLogo(size: 26),
        brandColor: const Color(0xFF4285F4),
        customMessage: LanguageService.text(
          'Login Google di browser membutuhkan Web Client ID (--dart-define=GOOGLE_WEB_CLIENT_ID). Di APK Android, pilih akun Google langsung tersedia.',
          'Google Sign-In on web requires a Web Client ID. Please use the Android APK or sign in with email and password.',
        ),
      );
    }

    try {
      try {
        await _googleSignIn.signOut();
      } catch (_) {}

      final account = await _googleSignIn.signIn();
      if (account == null) {
        return null;
      }

      if (!context.mounted) return null;
      var loadingOpen = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
        ),
      ).then((_) => loadingOpen = false);

      try {
        final auth = await account.authentication;
        final token = (auth.idToken != null && auth.idToken!.isNotEmpty)
            ? auth.idToken!
            : (auth.accessToken ?? '');

        if (token.isEmpty) {
          return AuthResult(
            success: false,
            message: LanguageService.text(
              'Token OAuth Google kosong. Pastikan Google Auth Platform & test user Gmail sudah aktif.',
              'Google OAuth token is empty. Ensure Google Auth Platform and test user are configured.',
            ),
          );
        }

        return await AuthService.instance.loginWithGoogle(googleToken: token);
      } finally {
        if (loadingOpen && context.mounted) {
          Navigator.of(context, rootNavigator: true).pop();
        }
      }
    } on PlatformException catch (e) {
      final code = e.code.toLowerCase();
      final msg = (e.message ?? '').toLowerCase();
      if (code.contains('cancel') || msg.contains('canceled')) {
        return null;
      }
      if (msg.contains('apiexception: 10') || msg.contains('sign_in_failed')) {
        return AuthResult(
          success: false,
          message: LanguageService.text(
            'Konfigurasi Google Sign-In ditolak (kode 10). Pastikan SHA-1 APK sesuai dan email tester terdaftar di Google Cloud Audience.',
            'Google Sign-In configuration error (code 10). Check SHA-1 fingerprint and test user list.',
          ),
        );
      }
      return AuthResult(
        success: false,
        message: LanguageService.text(
          'Gagal masuk dengan Google (${e.code}): ${e.message ?? ''}',
          'Google Sign-In failed (${e.code}): ${e.message ?? ''}',
        ),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: LanguageService.text(
          'Terjadi kesalahan saat masuk dengan Google: $e',
          'Unexpected error during Google Sign-In: $e',
        ),
      );
    }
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
    String? customMessage,
  }) async {
    return showModalBottomSheet<AuthResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SocialInfoSheet(
        provider: provider,
        icon: icon,
        brandColor: brandColor,
        customMessage: customMessage,
      ),
    );
  }
}

class _SocialInfoSheet extends StatelessWidget {
  final String provider;
  final Widget icon;
  final Color brandColor;
  final String? customMessage;

  const _SocialInfoSheet({
    required this.provider,
    required this.icon,
    required this.brandColor,
    this.customMessage,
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
            customMessage ??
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
