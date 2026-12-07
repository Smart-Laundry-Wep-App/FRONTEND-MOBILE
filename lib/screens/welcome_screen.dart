import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../services/language_service.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<({String title, String subtitle})> _slides(bool isEn) => [
    (
      title: isEn
          ? 'A Delightful Laundry Experience with SCA!'
          : 'Pengalaman Laundry yang Menyenangkan Bersama SCA!',
      subtitle: isEn
          ? 'All your laundry needs in a single tap — from choosing services and courier pickup-delivery to real-time order tracking.'
          : 'Semua kebutuhan cucian dalam satu kali akses mulai dari pesan layanan, antar-jemput kurir, hingga lacak pesanan real-time.',
    ),
    (
      title: isEn
          ? 'Pickup & Delivery Right to Your Doorstep'
          : 'Antar-Jemput Kurir & Lacak Lokasi Real-Time',
      subtitle: isEn
          ? 'Pick Self-Drop or Courier Delivery and monitor every wash stage transparently from pickup until delivery.'
          : 'Pilih Ambil Sendiri atau Delivery serta pantau setiap tahapan proses cucian secara transparan hingga tiba di lokasi Anda.',
    ),
    (
      title: isEn
          ? 'Flexible Weighing & Instant Payments'
          : 'Penimbangan Fleksibel & Pembayaran Praktis',
      subtitle: isEn
          ? 'Self-weigh or let our outlet staff weigh for you, then pay easily via QRIS, E-Wallet, or Cash.'
          : 'Pilih Timbang Sendiri atau Timbang di Toko oleh petugas kami, lalu bayar praktis lewat QRIS, E-Wallet, atau Tunai.',
    ),
  ];

  void _openLanguagePicker() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        final isEn = LanguageService.instance.isEnglish;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LanguageService.text('Pilih Bahasa', 'Choose Language'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                _LanguageChoiceTile(
                  code: 'ID',
                  label: LanguageService.indonesian,
                  selected: !isEn,
                  onTap: () {
                    LanguageService.instance.setLanguage(
                      LanguageService.indonesian,
                    );
                    Navigator.pop(sheetCtx);
                  },
                ),
                const SizedBox(height: 8),
                _LanguageChoiceTile(
                  code: 'EN',
                  label: LanguageService.english,
                  selected: isEn,
                  onTap: () {
                    LanguageService.instance.setLanguage(
                      LanguageService.english,
                    );
                    Navigator.pop(sheetCtx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _goToLogin() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
  }

  void _enterAsGuest() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const DashboardScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final isEn = LanguageService.instance.isEnglish;
        final slides = _slides(isEn);

        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Top Brand + Language Selector Row
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/logo_circle.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SCA Smart Laundry',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                isEn
                                    ? 'Clean Wash & On Time'
                                    : 'Cuci Bersih & Tepat Waktu',
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          key: const Key('welcome-language-pill'),
                          onTap: _openLanguagePicker,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFFCBD5E1),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF0F172A,
                                  ).withValues(alpha: 0.04),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _FlagBadge(isEnglish: isEn),
                                const SizedBox(width: 6),
                                Text(
                                  isEn ? 'EN' : 'ID',
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: AppColors.textDark,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Onboarding Illustration & Swipeable Copy
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final availHeight = constraints.maxHeight;
                      final availWidth = constraints.maxWidth;
                      final illusHeight = (availHeight * 0.56).clamp(
                        130.0,
                        300.0,
                      );
                      final illusWidth = math.min(
                        availWidth - 44,
                        illusHeight * (346 / 300),
                      );
                      final isCompact = availHeight < 360;

                      return PageView.builder(
                        controller: _pageController,
                        itemCount: slides.length,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                        },
                        itemBuilder: (context, index) {
                          final slide = slides[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(
                                  child: SizedBox(
                                    width: illusWidth,
                                    height: illusHeight,
                                    child: CustomPaint(
                                      painter: _WelcomeIllustrationPainter(
                                        slideIndex: index,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: isCompact ? 8 : 14),
                                Text(
                                  slide.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: isCompact ? 16.5 : 19.5,
                                    fontWeight: FontWeight.w800,
                                    height: 1.26,
                                    color: const Color(0xFF0F172A),
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                SizedBox(height: isCompact ? 4 : 8),
                                Text(
                                  slide.subtitle,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: isCompact ? 11.5 : 12.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.48,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                // 3-Dot Carousel Indicator
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(slides.length, (index) {
                        final isActive = _currentPage == index;
                        return GestureDetector(
                          onTap: () {
                            _pageController.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                            );
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: isActive ? 8 : 6,
                            height: isActive ? 8 : 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isActive
                                  ? AppColors.primary
                                  : const Color(0xFFCBD5E1),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),

                // Bottom Royal Blue Gradient Sheet
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.primaryLight,
                        AppColors.primary,
                        AppColors.primaryDark,
                      ],
                      stops: [0.0, 0.45, 1.0],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(26),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDark.withValues(alpha: 0.22),
                        blurRadius: 24,
                        offset: const Offset(0, -8),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 44,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 18),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                key: const Key('welcome-login-button'),
                                onPressed: _goToLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.primary,
                                  elevation: 3,
                                  shadowColor: const Color(
                                    0xFF0F172A,
                                  ).withValues(alpha: 0.18),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  isEn ? 'Sign In' : 'Masuk',
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: OutlinedButton(
                                key: const Key('welcome-guest-button'),
                                onPressed: _enterAsGuest,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    width: 1.8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  isEn
                                      ? 'Browse Without Account'
                                      : 'Masuk Tanpa Daftar',
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
}

class _FlagBadge extends StatelessWidget {
  const _FlagBadge({required this.isEnglish});

  final bool isEnglish;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 11,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 0.5),
      ),
      child: isEnglish
          ? Stack(
              children: [
                Container(color: const Color(0xFF1D4ED8)),
                Center(
                  child: Container(height: 3, color: Colors.white),
                ),
                Center(
                  child: Container(width: 3, color: Colors.white),
                ),
                Center(
                  child: Container(height: 1.6, color: const Color(0xFFDC2626)),
                ),
                Center(
                  child: Container(width: 1.6, color: const Color(0xFFDC2626)),
                ),
              ],
            )
          : Column(
              children: [
                Expanded(child: Container(color: const Color(0xFFDC2626))),
                Expanded(child: Container(color: Colors.white)),
              ],
            ),
    );
  }
}

class _LanguageChoiceTile extends StatelessWidget {
  const _LanguageChoiceTile({
    required this.code,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String code;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.inputFill : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.cardBorder,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            _FlagBadge(isEnglish: code == 'EN'),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: AppColors.textDark,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 18,
              ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeIllustrationPainter extends CustomPainter {
  const _WelcomeIllustrationPainter({required this.slideIndex});

  final int slideIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 346.0;
    final sy = size.height / 300.0;
    final s = math.min(sx, sy);

    canvas.save();
    canvas.translate(
      (size.width - 346.0 * s) / 2,
      (size.height - 300.0 * s) / 2,
    );
    canvas.scale(s, s);

    // Squircle backdrop clip
    final squircle = RRect.fromRectAndRadius(
      const Rect.fromLTWH(8, 8, 330, 266),
      const Radius.circular(92),
    );
    canvas.save();
    canvas.clipRRect(squircle);

    canvas.drawRect(
      const Rect.fromLTWH(8, 8, 330, 266),
      Paint()..color = AppColors.inputFill,
    );

    // Soft clouds
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.78);
    canvas.drawOval(const Rect.fromLTWH(24, 24, 88, 34), cloudPaint);
    canvas.drawOval(const Rect.fromLTWH(234, 28, 96, 38), cloudPaint);

    // Modern Laundry Outlet Building Facade
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 76, 306, 175),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFF8FAFC),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 76, 306, 175),
        const Radius.circular(8),
      ),
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Storefront Awning
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(82, 40, 182, 36),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFFE2E8F0),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(82, 40, 182, 36),
        const Radius.circular(10),
      ),
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(96, 49, 154, 16),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFC7D2FE),
    );

    // Front-load Washers Left & Right
    _drawWasher(canvas, 34, 102);
    _drawWasher(canvas, 246, 102);

    // Delivery Map Backdrop Left
    final mapRect = Path()
      ..moveTo(26, 130)
      ..lineTo(72, 118)
      ..lineTo(118, 128)
      ..lineTo(118, 233)
      ..lineTo(72, 223)
      ..lineTo(26, 236)
      ..close();
    canvas.drawPath(mapRect, Paint()..color = const Color(0xFFDBEAFE));
    final mapFold = Path()
      ..moveTo(72, 118)
      ..lineTo(118, 128)
      ..lineTo(118, 233)
      ..lineTo(72, 223)
      ..close();
    canvas.drawPath(mapFold, Paint()..color = const Color(0xFFBFDBFE));
    canvas.drawPath(
      mapRect,
      Paint()
        ..color = const Color(0xFF93C5FD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final routePath = Path()
      ..moveTo(38, 206)
      ..quadraticBezierTo(62, 170, 102, 152);
    canvas.drawPath(
      routePath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      routePath,
      Paint()
        ..color = const Color(0xFF2563EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // Floor Strip
    canvas.drawRect(
      const Rect.fromLTWH(8, 230, 330, 48),
      Paint()..color = const Color(0xFFE2E8F0),
    );

    canvas.restore(); // end squircle clip

    // Floating Soap Bubbles
    _drawBubble(canvas, const Offset(96, 86), 10);
    _drawBubble(canvas, const Offset(250, 96), 13);
    _drawBubble(canvas, const Offset(272, 72), 7);

    // Character Ground Shadow
    canvas.drawOval(
      const Rect.fromLTWH(96, 266, 152, 16),
      Paint()..color = AppColors.primaryDark.withValues(alpha: 0.16),
    );

    // Big 3D GPS Pin Left
    _drawPin(canvas, const Offset(36, 160), 72);

    // Small GPS Pin Right
    _drawPin(canvas, const Offset(248, 210), 34);

    // Laundry Basket Right of Character
    _drawLaundryBasket(canvas, const Offset(194, 150));

    // Stylized Customer Character
    _drawCharacter(canvas, const Offset(118, 28), slideIndex);

    canvas.restore();
  }

  void _drawWasher(Canvas canvas, double x, double y) {
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, 66, 86),
      const Radius.circular(8),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFE2E8F0));
    canvas.drawRRect(
      body,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 10, y + 8, 22, 5),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF94A3B8),
    );
    final drumCenter = Offset(x + 33, y + 46);
    canvas.drawCircle(drumCenter, 20, Paint()..color = Colors.white);
    canvas.drawCircle(
      drumCenter,
      20,
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      drumCenter,
      13,
      Paint()..color = const Color(0xFFDBEAFE),
    );
  }

  void _drawBubble(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = const Color(0xFFDBEAFE).withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.inputBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _drawPin(Canvas canvas, Offset topLeft, double width) {
    final r = width / 2;
    final h = width * (88 / 72);
    final cx = topLeft.dx + r;
    final cy = topLeft.dy + r;
    final path = Path()
      ..moveTo(cx, topLeft.dy)
      ..cubicTo(
        cx - r * 0.55,
        topLeft.dy,
        topLeft.dx,
        topLeft.dy + r * 0.45,
        topLeft.dx,
        cy,
      )
      ..cubicTo(
        topLeft.dx,
        topLeft.dy + h * 0.68,
        cx,
        topLeft.dy + h,
        cx,
        topLeft.dy + h,
      )
      ..cubicTo(
        cx,
        topLeft.dy + h,
        topLeft.dx + width,
        topLeft.dy + h * 0.68,
        topLeft.dx + width,
        cy,
      )
      ..cubicTo(
        topLeft.dx + width,
        topLeft.dy + r * 0.45,
        cx + r * 0.55,
        topLeft.dy,
        cx,
        topLeft.dy,
      )
      ..close();

    final rect = Rect.fromLTWH(topLeft.dx, topLeft.dy, width, h);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4664E8), AppColors.primary],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      Offset(cx, topLeft.dy + width * 0.47),
      width * 0.19,
      Paint()..color = Colors.white,
    );
  }

  void _drawLaundryBasket(Canvas canvas, Offset origin) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);

    // Handle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(19, -12, 22, 16),
        const Radius.circular(4),
      ),
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Folded clean clothes peeking out
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(6, -6, 48, 14),
        const Radius.circular(6),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(12, -13, 36, 10),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFDBEAFE),
    );

    // Basket body
    const bodyRect = Rect.fromLTWH(0, 6, 60, 94);
    final bodyRRect = RRect.fromRectAndRadius(
      bodyRect,
      const Radius.circular(10),
    );
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
        ).createShader(bodyRect),
    );
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..color = const Color(0xFF1D4ED8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final ribPaint = Paint()
      ..color = const Color(0xFF93C5FD)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(16, 22), const Offset(16, 86), ribPaint);
    canvas.drawLine(const Offset(30, 22), const Offset(30, 86), ribPaint);
    canvas.drawLine(const Offset(44, 22), const Offset(44, 86), ribPaint);

    canvas.restore();
  }

  void _drawCharacter(Canvas canvas, Offset origin, int slideIndex) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);

    final outlinePaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Backpack
    canvas.drawOval(
      const Rect.fromLTWH(16, 60, 32, 52),
      Paint()..color = const Color(0xFF1E293B),
    );

    // Legs
    final pantsShader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [AppColors.primaryLight, AppColors.primaryDark],
    ).createShader(const Rect.fromLTWH(20, 120, 70, 115));
    final pantsPaint = Paint()..shader = pantsShader;

    final leftLeg = Path()
      ..moveTo(38, 148)
      ..lineTo(22, 230)
      ..lineTo(42, 232)
      ..lineTo(54, 152)
      ..close();
    canvas.drawPath(leftLeg, pantsPaint);
    canvas.drawPath(leftLeg, outlinePaint);

    final rightLeg = Path()
      ..moveTo(54, 148)
      ..lineTo(66, 232)
      ..lineTo(88, 228)
      ..lineTo(72, 146)
      ..close();
    canvas.drawPath(rightLeg, pantsPaint);
    canvas.drawPath(rightLeg, outlinePaint);

    // Sneakers
    final shoePaint = Paint()..color = const Color(0xFF60A5FA);
    final leftShoe = Path()
      ..moveTo(16, 234)
      ..quadraticBezierTo(10, 244, 24, 246)
      ..lineTo(44, 246)
      ..lineTo(42, 232)
      ..close();
    canvas.drawPath(leftShoe, shoePaint);
    canvas.drawPath(leftShoe, outlinePaint);

    final rightShoe = Path()
      ..moveTo(66, 232)
      ..lineTo(90, 230)
      ..quadraticBezierTo(100, 242, 88, 245)
      ..lineTo(66, 245)
      ..close();
    canvas.drawPath(rightShoe, shoePaint);
    canvas.drawPath(rightShoe, outlinePaint);

    // Shirt torso
    final shirtPath = Path()
      ..moveTo(32, 62)
      ..cubicTo(32, 54, 72, 54, 74, 66)
      ..lineTo(76, 116)
      ..lineTo(32, 116)
      ..close();
    canvas.drawPath(
      shirtPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: slideIndex == 1
              ? [const Color(0xFF3B82F6), AppColors.primary]
              : [const Color(0xFF4664E8), AppColors.primary],
        ).createShader(const Rect.fromLTWH(32, 54, 46, 62)),
    );
    canvas.drawPath(shirtPath, outlinePaint);

    // Belt ribbon
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(33, 114, 43, 7),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF93C5FD),
    );

    // Pants top
    final pantsTop = Path()
      ..moveTo(33, 121)
      ..lineTo(76, 121)
      ..lineTo(74, 152)
      ..lineTo(36, 152)
      ..close();
    canvas.drawPath(pantsTop, pantsPaint);
    canvas.drawPath(pantsTop, outlinePaint);

    // Arms & smartphone
    final armPaint = Paint()
      ..color = const Color(0xFFFED7AA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final rightArm = Path()
      ..moveTo(72, 70)
      ..lineTo(94, 86)
      ..lineTo(98, 68);
    canvas.drawPath(rightArm, armPaint);

    canvas.save();
    canvas.translate(98, 64);
    canvas.rotate(0.24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-6, -10, 12, 20),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, -7, 8, 14),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFF93C5FD),
    );
    canvas.restore();

    final leftArm = Path()
      ..moveTo(35, 72)
      ..lineTo(24, 96)
      ..lineTo(36, 108);
    canvas.drawPath(leftArm, armPaint);

    // Neck & Head
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(46, 44, 12, 14),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFFED7AA),
    );
    canvas.drawCircle(
      const Offset(54, 30),
      18,
      Paint()..color = const Color(0xFFFED7AA),
    );
    canvas.drawCircle(const Offset(54, 30), 18, outlinePaint);

    // Hair Bob Cut
    final hairPath = Path()
      ..moveTo(34, 32)
      ..cubicTo(34, 12, 74, 10, 74, 32)
      ..cubicTo(74, 38, 70, 42, 66, 42)
      ..cubicTo(68, 32, 62, 24, 52, 24)
      ..cubicTo(42, 24, 38, 32, 39, 42)
      ..cubicTo(35, 42, 34, 38, 34, 32)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = const Color(0xFF1E293B));

    // Eyes & Smile
    final eyePaint = Paint()..color = const Color(0xFF0F172A);
    canvas.drawCircle(const Offset(50, 31), 1.8, eyePaint);
    canvas.drawCircle(const Offset(62, 31), 1.8, eyePaint);
    canvas.drawPath(
      Path()
        ..moveTo(53, 38)
        ..quadraticBezierTo(57, 41, 61, 38),
      Paint()
        ..color = const Color(0xFF9A3412)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WelcomeIllustrationPainter oldDelegate) {
    return oldDelegate.slideIndex != slideIndex;
  }
}
