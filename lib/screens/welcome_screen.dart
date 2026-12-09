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

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _ambientController;
  late final AnimationController _entranceController;
  int _currentPage = 0;
  bool _animationsDisabled = false;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations != _animationsDisabled ||
        (!_entranceController.isCompleted && !_entranceController.isAnimating)) {
      _animationsDisabled = disableAnimations;
      if (disableAnimations) {
        _ambientController.stop();
        _entranceController.value = 1.0;
      } else {
        if (!_ambientController.isAnimating) {
          _ambientController.repeat();
        }
        if (!_entranceController.isCompleted &&
            !_entranceController.isAnimating) {
          _entranceController.forward();
        }
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _ambientController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  double get _livePage {
    if (_pageController.hasClients && _pageController.position.haveDimensions) {
      return _pageController.page ?? _currentPage.toDouble();
    }
    return _currentPage.toDouble();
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
    final parallaxListenable = Listenable.merge([
      _pageController,
      _ambientController,
      _entranceController,
    ]);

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

                // Multi-Layer 2.5D Parallax Onboarding Illustration & Copy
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

                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          // Parallax Illustration Stage synchronized with PageView
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            bottom: isCompact ? 118 : 138,
                            child: AnimatedBuilder(
                              animation: parallaxListenable,
                              builder: (context, _) {
                                final page = _livePage;
                                final tau =
                                    _ambientController.value * math.pi * 2;
                                final intro = Curves.easeOutCubic.transform(
                                  _entranceController.value,
                                );
                                return Center(
                                  child: _ParallaxIllustrationStage(
                                    width: illusWidth,
                                    height: illusHeight,
                                    viewportWidth: availWidth,
                                    page: page,
                                    tau: tau,
                                    intro: intro,
                                    isEn: isEn,
                                  ),
                                );
                              },
                            ),
                          ),

                          // Interactive Swipe PageView with Staggered Text Parallax
                          PageView.builder(
                            controller: _pageController,
                            itemCount: slides.length,
                            onPageChanged: (index) {
                              setState(() => _currentPage = index);
                            },
                            itemBuilder: (context, index) {
                              final slide = slides[index];
                              return AnimatedBuilder(
                                animation: parallaxListenable,
                                builder: (context, _) {
                                  final page = _livePage;
                                  final rel = index - page;
                                  final intro = Curves.easeOutCubic.transform(
                                    _entranceController.value,
                                  );
                                  final alpha =
                                      ((1.0 - rel.abs() * 1.35).clamp(
                                        0.0,
                                        1.0,
                                      )) *
                                      intro;

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Reserve exact illustration space cleanly
                                        SizedBox(height: illusHeight),
                                        SizedBox(height: isCompact ? 8 : 14),
                                        Opacity(
                                          opacity: alpha,
                                          child: Transform.translate(
                                            offset: Offset(
                                              rel * availWidth * 0.14,
                                              (1.0 - intro) * 10,
                                            ),
                                            child: Text(
                                              slide.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: isCompact
                                                    ? 16.5
                                                    : 19.5,
                                                fontWeight: FontWeight.w800,
                                                height: 1.26,
                                                color: const Color(0xFF0F172A),
                                                letterSpacing: -0.2,
                                              ),
                                            ),
                                          ),
                                        ),
                                        SizedBox(height: isCompact ? 4 : 8),
                                        Opacity(
                                          opacity: alpha,
                                          child: Transform.translate(
                                            offset: Offset(
                                              rel * availWidth * 0.34,
                                              (1.0 - intro) * 14,
                                            ),
                                            child: Text(
                                              slide.subtitle,
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: isCompact
                                                    ? 11.5
                                                    : 12.5,
                                                fontWeight: FontWeight.w500,
                                                height: 1.48,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // Morphing 3-Dot Carousel Indicator
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 12),
                  child: AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, _) {
                      final page = _livePage;
                      return Container(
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
                            final active =
                                (1.0 - (index - page).abs()).clamp(0.0, 1.0);
                            final dotWidth = 6.0 + 14.0 * active;
                            final dotColor = Color.lerp(
                              const Color(0xFFCBD5E1),
                              AppColors.primary,
                              active,
                            );
                            return GestureDetector(
                              onTap: () {
                                _pageController.animateToPage(
                                  index,
                                  duration: const Duration(milliseconds: 420),
                                  curve: Curves.easeOutCubic,
                                );
                              },
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                width: dotWidth,
                                height: 6,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: dotColor,
                                ),
                              ),
                            );
                          }),
                        ),
                      );
                    },
                  ),
                ),

                // Bottom Royal Blue Gradient Sheet with Subtle Ambient Sheen
                AnimatedBuilder(
                  animation: parallaxListenable,
                  builder: (context, child) {
                    final intro = Curves.easeOutCubic.transform(
                      _entranceController.value,
                    );
                    final tau = _ambientController.value * math.pi * 2;
                    final btnScale = 1.0 + math.sin(tau * 2) * 0.006;

                    return Transform.translate(
                      offset: Offset(0, (1.0 - intro) * 24),
                      child: Container(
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
                              color: AppColors.primaryDark.withValues(
                                alpha: 0.22,
                              ),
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
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  Transform.scale(
                                    scale: btnScale,
                                    child: SizedBox(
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
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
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
                                          color: Colors.white.withValues(
                                            alpha: 0.92,
                                          ),
                                          width: 1.8,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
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
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ParallaxIllustrationStage extends StatelessWidget {
  const _ParallaxIllustrationStage({
    required this.width,
    required this.height,
    required this.viewportWidth,
    required this.page,
    required this.tau,
    required this.intro,
    required this.isEn,
  });

  final double width;
  final double height;
  final double viewportWidth;
  final double page;
  final double tau;
  final double intro;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    final ambX = math.sin(tau) * 5.5;
    final ambY = math.cos(tau * 2) * 3.2;
    final tiltRad = ((page - page.roundToDouble()) * -0.14).clamp(-0.14, 0.14);

    // Smooth background tint morph across slides
    final squircleColor = page <= 1.0
        ? Color.lerp(
            AppColors.inputFill,
            const Color(0xFFEFF6FF),
            page.clamp(0.0, 1.0),
          )!
        : Color.lerp(
            const Color(0xFFEFF6FF),
            const Color(0xFFEEF2FF),
            (page - 1.0).clamp(0.0, 1.0),
          )!;

    return SizedBox(
      width: viewportWidth,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Depth 0: Persistent Atmospheric Squircle + Drifting Clouds
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(tiltRad + math.sin(tau) * 0.025)
              ..translateByDouble(
                ambX * 0.4,
                ambY * 0.4 + (1.0 - intro) * 14,
                0.0,
                1.0,
              )
              ..scaleByDouble(0.94 + 0.06 * intro, 0.94 + 0.06 * intro, 1.0, 1.0),
            child: SizedBox(
              width: width,
              height: height,
              child: CustomPaint(
                painter: _BackdropCloudsPainter(
                  squircleColor: squircleColor,
                  cloudOffset: -page * 14.0 + math.sin(tau) * 8.0,
                ),
              ),
            ),
          ),

          // Slide 0: Outlet + Washers + Pins + Basket + Character
          if (page < 1.15)
            _buildSlide0(rel: 0.0 - page, ambX: ambX, ambY: ambY),

          // Slide 1: Map + Sonar Pin + Courier Scooter + Live Badge
          if (page > -0.15 && page < 2.15)
            _buildSlide1(rel: 1.0 - page, ambX: ambX, ambY: ambY),

          // Slide 2: Counter + QRIS + Scale 3.5kg + Phone Checkout + Payment Chips
          if (page > 0.85)
            _buildSlide2(rel: 2.0 - page, ambX: ambX, ambY: ambY),
        ],
      ),
    );
  }

  Widget _buildSlide0({
    required double rel,
    required double ambX,
    required double ambY,
  }) {
    final alpha = ((1.0 - rel.abs() * 1.35).clamp(0.0, 1.0)) * intro;
    if (alpha <= 0.005) return const SizedBox.shrink();

    return Opacity(
      opacity: alpha,
      child: SizedBox(
        width: viewportWidth,
        height: height,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            _parallaxLayer(
              rel: rel,
              speed: 0.46,
              ambX: ambX * 0.45,
              ambY: ambY * 0.45,
              painter: _Slide0BuildingPainter(wavePhase: tau * 3),
            ),
            _parallaxLayer(
              rel: rel,
              speed: 0.82,
              ambX: ambX * 0.9,
              ambY: ambY * 0.6 + math.sin(tau * 3) * -4.0,
              painter: const _Slide0BubblesPainter(),
            ),
            _parallaxLayer(
              rel: rel,
              speed: 0.98,
              ambX: ambX * 1.0,
              ambY: ambY * 0.7 + math.sin(tau * 2 + 0.8) * -2.0,
              painter: const _Slide0PropsPainter(),
            ),
            _parallaxLayer(
              rel: rel,
              speed: 1.24,
              ambX: ambX * 1.3,
              ambY: ambY * 0.9 + math.sin(tau * 2) * -3.0,
              tiltZ: rel * -0.045,
              painter: _Slide0HeroPainter(armWave: math.sin(tau * 3) * 0.045),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlide1({
    required double rel,
    required double ambX,
    required double ambY,
  }) {
    final alpha = ((1.0 - rel.abs() * 1.35).clamp(0.0, 1.0)) * intro;
    if (alpha <= 0.005) return const SizedBox.shrink();

    final t = tau / (math.pi * 2); // 0..1 loop

    return Opacity(
      opacity: alpha,
      child: SizedBox(
        width: viewportWidth,
        height: height,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            _parallaxLayer(
              rel: rel,
              speed: 0.46,
              ambX: ambX * 0.4,
              ambY: ambY * 0.45,
              painter: _Slide1MapPainter(dashPhase: t * 32.0),
            ),
            _parallaxLayer(
              rel: rel,
              speed: 0.86,
              ambX: ambX * 0.85,
              ambY: ambY * 0.65,
              painter: _Slide1PinsPainter(pulse: t),
            ),
            _parallaxLayer(
              rel: rel,
              speed: 1.24,
              ambX: ambX * 1.3,
              ambY: ambY * 0.9 + math.sin(tau * 4) * -2.5,
              tiltZ: rel * -0.055,
              painter: const _Slide1CourierHeroPainter(),
            ),
            _parallaxLayer(
              rel: rel,
              speed: 1.48,
              ambX: ambX * 1.5,
              ambY: ambY * 1.1 + math.cos(tau * 2) * -3.8,
              painter: _Slide1LiveBadgePainter(isEn: isEn),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlide2({
    required double rel,
    required double ambX,
    required double ambY,
  }) {
    final alpha = ((1.0 - rel.abs() * 1.35).clamp(0.0, 1.0)) * intro;
    if (alpha <= 0.005) return const SizedBox.shrink();

    return Opacity(
      opacity: alpha,
      child: SizedBox(
        width: viewportWidth,
        height: height,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            _parallaxLayer(
              rel: rel,
              speed: 0.46,
              ambX: ambX * 0.45,
              ambY: ambY * 0.45,
              painter: const _Slide2CounterPainter(),
            ),
            _parallaxLayer(
              rel: rel,
              speed: 0.92,
              ambX: ambX * 0.95,
              ambY: ambY * 0.7 + math.sin(tau * 2 + 1.0) * -2.0,
              painter: const _Slide2ScalePainter(),
            ),
            _parallaxLayer(
              rel: rel,
              speed: 1.24,
              ambX: ambX * 1.3,
              ambY: ambY * 0.9 + math.cos(tau * 2) * -3.2,
              tiltZ: rel * -0.045,
              painter: _Slide2CheckoutPhonePainter(isEn: isEn),
            ),
            _parallaxLayer(
              rel: rel,
              speed: 1.48,
              ambX: ambX * 1.55,
              ambY: ambY * 1.15 + math.sin(tau * 3) * -4.0,
              painter: const _Slide2PaymentPillsPainter(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _parallaxLayer({
    required double rel,
    required double speed,
    required double ambX,
    required double ambY,
    double tiltZ = 0.0,
    required CustomPainter painter,
  }) {
    final dx = rel * viewportWidth * speed + ambX;
    final dy = ambY + (1.0 - intro) * (16.0 * speed);
    final scale = (1.0 - rel.abs() * 0.07).clamp(0.85, 1.0);

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.rotate(
        angle: tiltZ,
        child: Transform.scale(
          scale: scale,
          child: SizedBox(
            width: width,
            height: height,
            child: CustomPaint(painter: painter),
          ),
        ),
      ),
    );
  }
}

void _withSceneScale(Canvas canvas, Size size, void Function() paintScene) {
  final sx = size.width / 346.0;
  final sy = size.height / 300.0;
  final s = math.min(sx, sy);

  canvas.save();
  canvas.translate((size.width - 346.0 * s) / 2, (size.height - 300.0 * s) / 2);
  canvas.scale(s, s);
  paintScene();
  canvas.restore();
}

void _drawGpsPin(Canvas canvas, Offset topLeft, double width) {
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

void _drawLaundryBasket(
  Canvas canvas,
  Offset origin, {
  double scaleX = 1.0,
  double scaleY = 1.0,
}) {
  canvas.save();
  canvas.translate(origin.dx, origin.dy);
  canvas.scale(scaleX, scaleY);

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

void _drawSceneText(
  Canvas canvas,
  String text,
  Offset offset, {
  double fontSize = 10,
  FontWeight fontWeight = FontWeight.w700,
  Color color = const Color(0xFF0F172A),
  TextAlign textAlign = TextAlign.left,
  double? maxWidth,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
    textAlign: textAlign,
  )..layout(maxWidth: maxWidth ?? double.infinity);

  final drawOffset = textAlign == TextAlign.center
      ? Offset(offset.dx - tp.width / 2, offset.dy)
      : offset;
  tp.paint(canvas, drawOffset);
}

class _BackdropCloudsPainter extends CustomPainter {
  const _BackdropCloudsPainter({
    required this.squircleColor,
    required this.cloudOffset,
  });

  final Color squircleColor;
  final double cloudOffset;

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      final squircle = RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 8, 330, 266),
        const Radius.circular(92),
      );
      canvas.save();
      canvas.clipRRect(squircle);

      canvas.drawRect(
        const Rect.fromLTWH(8, 8, 330, 266),
        Paint()..color = squircleColor,
      );

      final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.8);
      canvas.drawOval(
        Rect.fromLTWH(24 + cloudOffset, 24, 88, 34),
        cloudPaint,
      );
      canvas.drawOval(
        Rect.fromLTWH(234 - cloudOffset * 0.7, 28, 96, 38),
        cloudPaint,
      );

      canvas.drawRect(
        const Rect.fromLTWH(8, 230, 330, 48),
        Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: 0.75),
      );

      canvas.restore();
    });
  }

  @override
  bool shouldRepaint(covariant _BackdropCloudsPainter oldDelegate) {
    return oldDelegate.squircleColor != squircleColor ||
        oldDelegate.cloudOffset != cloudOffset;
  }
}

class _Slide0BuildingPainter extends CustomPainter {
  const _Slide0BuildingPainter({required this.wavePhase});

  final double wavePhase;

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      // Modern Laundry Outlet Facade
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

      _drawWasher(canvas, 34, 102, math.sin(wavePhase) * 0.14);
      _drawWasher(canvas, 246, 102, math.sin(wavePhase + 1.0) * 0.14);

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
    });
  }

  void _drawWasher(Canvas canvas, double x, double y, double tilt) {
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

    // Animated water swirl inside drum
    canvas.save();
    canvas.translate(drumCenter.dx, drumCenter.dy);
    canvas.rotate(tilt);
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 13)),
    );
    final wave = Path()
      ..moveTo(-14, 1)
      ..quadraticBezierTo(-7, -4, 0, 1)
      ..quadraticBezierTo(7, 6, 14, 1)
      ..lineTo(14, 15)
      ..lineTo(-14, 15)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.6),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Slide0BuildingPainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase;
  }
}

class _Slide0BubblesPainter extends CustomPainter {
  const _Slide0BubblesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      _drawBubble(canvas, const Offset(96, 86), 10);
      _drawBubble(canvas, const Offset(250, 96), 13);
      _drawBubble(canvas, const Offset(272, 72), 7);
    });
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

  @override
  bool shouldRepaint(covariant _Slide0BubblesPainter oldDelegate) => false;
}

class _Slide0PropsPainter extends CustomPainter {
  const _Slide0PropsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      canvas.drawOval(
        const Rect.fromLTWH(96, 266, 152, 16),
        Paint()..color = AppColors.primaryDark.withValues(alpha: 0.16),
      );
      _drawGpsPin(canvas, const Offset(36, 160), 72);
      _drawGpsPin(canvas, const Offset(248, 210), 34);
      _drawLaundryBasket(canvas, const Offset(194, 150));
    });
  }

  @override
  bool shouldRepaint(covariant _Slide0PropsPainter oldDelegate) => false;
}

class _Slide0HeroPainter extends CustomPainter {
  const _Slide0HeroPainter({required this.armWave});

  final double armWave;

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      canvas.save();
      canvas.translate(118, 28);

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
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4664E8), AppColors.primary],
          ).createShader(const Rect.fromLTWH(32, 54, 46, 62)),
      );
      canvas.drawPath(shirtPath, outlinePaint);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(33, 114, 43, 7),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF93C5FD),
      );

      final pantsTop = Path()
        ..moveTo(33, 121)
        ..lineTo(76, 121)
        ..lineTo(74, 152)
        ..lineTo(36, 152)
        ..close();
      canvas.drawPath(pantsTop, pantsPaint);
      canvas.drawPath(pantsTop, outlinePaint);

      // Arms & smartphone with gentle animated wave
      final armPaint = Paint()
        ..color = const Color(0xFFFED7AA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.save();
      canvas.translate(72, 70);
      canvas.rotate(armWave);
      final rightArm = Path()
        ..moveTo(0, 0)
        ..lineTo(22, 16)
        ..lineTo(26, -2);
      canvas.drawPath(rightArm, armPaint);

      canvas.save();
      canvas.translate(26, -6);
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
      canvas.restore();

      final leftArm = Path()
        ..moveTo(35, 72)
        ..lineTo(24, 96)
        ..lineTo(36, 108);
      canvas.drawPath(leftArm, armPaint);

      // Head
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

      final hairPath = Path()
        ..moveTo(34, 32)
        ..cubicTo(34, 12, 74, 10, 74, 32)
        ..cubicTo(74, 38, 70, 42, 66, 42)
        ..cubicTo(68, 32, 62, 24, 52, 24)
        ..cubicTo(42, 24, 38, 32, 39, 42)
        ..cubicTo(35, 42, 34, 38, 34, 32)
        ..close();
      canvas.drawPath(hairPath, Paint()..color = const Color(0xFF1E293B));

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
    });
  }

  @override
  bool shouldRepaint(covariant _Slide0HeroPainter oldDelegate) {
    return oldDelegate.armWave != armWave;
  }
}

class _Slide1MapPainter extends CustomPainter {
  const _Slide1MapPainter({required this.dashPhase});

  final double dashPhase;

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      final card = RRect.fromRectAndRadius(
        const Rect.fromLTWH(26, 44, 294, 196),
        const Radius.circular(22),
      );
      canvas.drawRRect(card, Paint()..color = const Color(0xFFE0EAFF));
      canvas.drawRRect(
        card,
        Paint()
          ..color = const Color(0xFFBFDBFE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );

      // Stylized Map Roads
      final roadPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(26, 108), const Offset(320, 92), roadPaint);
      canvas.drawLine(
        const Offset(26, 176),
        const Offset(320, 158),
        roadPaint,
      );
      canvas.drawLine(const Offset(112, 44), const Offset(98, 240), roadPaint);
      canvas.drawLine(
        const Offset(228, 44),
        const Offset(242, 240),
        roadPaint,
      );

      // Active Courier Route
      final route = Path()
        ..moveTo(72, 204)
        ..cubicTo(122, 198, 134, 128, 192, 126)
        ..cubicTo(236, 124, 252, 90, 278, 82);
      canvas.drawPath(
        route,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );

      _drawDashedPath(
        canvas,
        route,
        Paint()
          ..color = const Color(0xFF2563EB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
        dashLength: 9,
        gapLength: 7,
        phase: dashPhase,
      );

      // Destination Home Mini Card
      canvas.save();
      canvas.translate(246, 52);
      final homeBox = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 58, 42),
        const Radius.circular(10),
      );
      canvas.drawRRect(homeBox, Paint()..color = Colors.white);
      canvas.drawRRect(
        homeBox,
        Paint()
          ..color = const Color(0xFFCBD5E1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      final house = Path()
        ..moveTo(16, 24)
        ..lineTo(29, 13)
        ..lineTo(42, 24)
        ..lineTo(42, 33)
        ..lineTo(33, 33)
        ..lineTo(33, 26)
        ..lineTo(25, 26)
        ..lineTo(25, 33)
        ..lineTo(16, 33)
        ..close();
      canvas.drawPath(house, Paint()..color = AppColors.primary);
      canvas.restore();
    });
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dashLength,
    required double gapLength,
    required double phase,
  }) {
    final step = dashLength + gapLength;
    for (final metric in path.computeMetrics()) {
      final total = metric.length;
      double d = -(phase % step);
      while (d < total) {
        final start = math.max(0.0, d);
        final end = math.min(total, d + dashLength);
        if (end > start) {
          canvas.drawPath(metric.extractPath(start, end), paint);
        }
        d += step;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Slide1MapPainter oldDelegate) {
    return oldDelegate.dashPhase != dashPhase;
  }
}

class _Slide1PinsPainter extends CustomPainter {
  const _Slide1PinsPainter({required this.pulse});

  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      canvas.drawOval(
        const Rect.fromLTWH(94, 255, 164, 18),
        Paint()..color = AppColors.primaryDark.withValues(alpha: 0.15),
      );

      final p1 = (pulse * 0.9) % 1.0;
      final p2 = (pulse * 0.9 + 0.5) % 1.0;
      canvas.drawCircle(
        const Offset(72, 196),
        14.0 + p1 * 24.0,
        Paint()
          ..color = const Color(0xFF3B82F6).withValues(alpha: (1 - p1) * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawCircle(
        const Offset(72, 196),
        14.0 + p2 * 24.0,
        Paint()
          ..color = const Color(0xFF60A5FA).withValues(alpha: (1 - p2) * 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      canvas.save();
      canvas.translate(46, 134);
      canvas.scale(0.72, 0.72);
      _drawGpsPin(canvas, Offset.zero, 72);
      canvas.restore();
    });
  }

  @override
  bool shouldRepaint(covariant _Slide1PinsPainter oldDelegate) {
    return oldDelegate.pulse != pulse;
  }
}

class _Slide1CourierHeroPainter extends CustomPainter {
  const _Slide1CourierHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      canvas.save();
      canvas.translate(96, 84);

      final darkStroke = Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      // Back rack laundry box
      final box = RRect.fromRectAndRadius(
        const Rect.fromLTWH(6, 48, 44, 38),
        const Radius.circular(8),
      );
      canvas.drawRRect(box, Paint()..color = const Color(0xFF2563EB));
      canvas.drawRRect(
        box,
        Paint()
          ..color = AppColors.primaryDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(13, 57, 30, 7),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF93C5FD),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(13, 68, 20, 5),
          const Radius.circular(2.5),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );

      // Wheels
      canvas.drawCircle(
        const Offset(38, 136),
        21,
        Paint()..color = const Color(0xFF1E293B),
      );
      canvas.drawCircle(
        const Offset(38, 136),
        10,
        Paint()..color = const Color(0xFFCBD5E1),
      );
      canvas.drawCircle(
        const Offset(132, 136),
        21,
        Paint()..color = const Color(0xFF1E293B),
      );
      canvas.drawCircle(
        const Offset(132, 136),
        10,
        Paint()..color = const Color(0xFFCBD5E1),
      );

      // Scooter body
      final scooter = Path()
        ..moveTo(26, 112)
        ..quadraticBezierTo(42, 86, 74, 96)
        ..lineTo(104, 96)
        ..lineTo(116, 64)
        ..lineTo(134, 64)
        ..lineTo(126, 118)
        ..quadraticBezierTo(104, 128, 32, 124)
        ..close();
      canvas.drawPath(scooter, Paint()..color = AppColors.primary);
      canvas.drawPath(
        scooter,
        Paint()
          ..color = AppColors.primaryDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(128, 72, 12, 10),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFFFDE047),
      );

      // Rider torso & leg
      final riderTorso = Path()
        ..moveTo(62, 42)
        ..cubicTo(64, 34, 94, 34, 96, 46)
        ..lineTo(94, 88)
        ..lineTo(60, 88)
        ..close();
      canvas.drawPath(riderTorso, Paint()..color = const Color(0xFF3B82F6));
      canvas.drawPath(riderTorso, darkStroke);

      canvas.drawLine(
        const Offset(88, 52),
        const Offset(116, 64),
        Paint()
          ..color = const Color(0xFFFED7AA)
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );

      final leg = Path()
        ..moveTo(68, 88)
        ..lineTo(76, 122)
        ..lineTo(92, 122);
      canvas.drawPath(
        leg,
        Paint()
          ..color = AppColors.primaryDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Head & Courier Helmet
      canvas.drawCircle(
        const Offset(78, 24),
        16,
        Paint()..color = const Color(0xFFFED7AA),
      );
      canvas.drawCircle(const Offset(78, 24), 16, darkStroke);
      final helmet = Path()
        ..moveTo(60, 22)
        ..cubicTo(60, 6, 96, 6, 96, 22)
        ..lineTo(98, 28)
        ..lineTo(64, 26)
        ..close();
      canvas.drawPath(helmet, Paint()..color = AppColors.primary);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(78, 18, 17, 8),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF93C5FD),
      );

      canvas.restore();
    });
  }

  @override
  bool shouldRepaint(covariant _Slide1CourierHeroPainter oldDelegate) => false;
}

class _Slide1LiveBadgePainter extends CustomPainter {
  const _Slide1LiveBadgePainter({required this.isEn});

  final bool isEn;

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      canvas.save();
      canvas.translate(130, 22);
      final card = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 194, 46),
        const Radius.circular(14),
      );
      canvas.drawShadow(
        Path()..addRRect(card),
        const Color(0xFF0F172A).withValues(alpha: 0.14),
        8,
        true,
      );
      canvas.drawRRect(card, Paint()..color = Colors.white);
      canvas.drawRRect(
        card,
        Paint()
          ..color = const Color(0xFFCBD5E1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );

      canvas.drawCircle(
        const Offset(20, 23),
        10,
        Paint()..color = const Color(0xFF22C55E).withValues(alpha: 0.22),
      );
      canvas.drawCircle(
        const Offset(20, 23),
        6,
        Paint()..color = const Color(0xFF22C55E),
      );

      _drawSceneText(
        canvas,
        isEn ? 'Courier On The Way' : 'Kurir Menuju Lokasi',
        const Offset(36, 9),
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF0F172A),
      );
      _drawSceneText(
        canvas,
        isEn ? 'ETA 5 mins • 1.2 km' : 'Estimasi tiba 5 menit • 1,2 km',
        const Offset(36, 25),
        fontSize: 9.0,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF2563EB),
      );
      canvas.restore();
    });
  }

  @override
  bool shouldRepaint(covariant _Slide1LiveBadgePainter oldDelegate) {
    return oldDelegate.isEn != isEn;
  }
}

class _Slide2CounterPainter extends CustomPainter {
  const _Slide2CounterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      final wall = RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 64, 286, 176),
        const Radius.circular(18),
      );
      canvas.drawRRect(wall, Paint()..color = const Color(0xFFF8FAFC));
      canvas.drawRRect(
        wall,
        Paint()
          ..color = const Color(0xFFCBD5E1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(44, 182, 258, 44),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFFE2E8F0),
      );

      final qrBoard = RRect.fromRectAndRadius(
        const Rect.fromLTWH(48, 80, 94, 86),
        const Radius.circular(12),
      );
      canvas.drawRRect(qrBoard, Paint()..color = const Color(0xFFEEF2FF));
      canvas.drawRRect(
        qrBoard,
        Paint()
          ..color = const Color(0xFFC7D2FE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

      final qrFrame = RRect.fromRectAndRadius(
        const Rect.fromLTWH(64, 92, 62, 54),
        const Radius.circular(6),
      );
      canvas.drawRRect(qrFrame, Paint()..color = Colors.white);
      canvas.drawRRect(
        qrFrame,
        Paint()
          ..color = AppColors.inputBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      final qrPaint = Paint()..color = AppColors.primary;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(72, 100, 14, 14),
          const Radius.circular(2),
        ),
        qrPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(104, 100, 14, 14),
          const Radius.circular(2),
        ),
        qrPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(72, 126, 14, 14),
          const Radius.circular(2),
        ),
        qrPaint,
      );
      canvas.drawRect(const Rect.fromLTWH(91, 103, 8, 8), qrPaint);
      canvas.drawRect(const Rect.fromLTWH(91, 116, 14, 8), qrPaint);
      canvas.drawRect(const Rect.fromLTWH(105, 128, 12, 12), qrPaint);

      _drawSceneText(
        canvas,
        'QRIS',
        const Offset(95, 149),
        fontSize: 9,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
        textAlign: TextAlign.center,
      );
    });
  }

  @override
  bool shouldRepaint(covariant _Slide2CounterPainter oldDelegate) => false;
}

class _Slide2ScalePainter extends CustomPainter {
  const _Slide2ScalePainter();

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      canvas.drawOval(
        const Rect.fromLTWH(88, 255, 172, 18),
        Paint()..color = AppColors.primaryDark.withValues(alpha: 0.16),
      );

      canvas.save();
      canvas.translate(80, 128);

      // Laundry Basket perched on scale
      _drawLaundryBasket(
        canvas,
        const Offset(4, 20),
        scaleX: 1.23,
        scaleY: 0.62,
      );

      // Scale Platform + Display
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-8, 84, 98, 12),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFF475569),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(2, 96, 78, 32),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFF1E293B),
      );
      final screen = RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 103, 50, 18),
        const Radius.circular(4),
      );
      canvas.drawRRect(screen, Paint()..color = const Color(0xFF0F172A));
      canvas.drawRRect(
        screen,
        Paint()
          ..color = const Color(0xFF3B82F6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      _drawSceneText(
        canvas,
        '3.5 kg',
        const Offset(41, 105),
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF60A5FA),
        textAlign: TextAlign.center,
      );

      canvas.restore();
    });
  }

  @override
  bool shouldRepaint(covariant _Slide2ScalePainter oldDelegate) => false;
}

class _Slide2CheckoutPhonePainter extends CustomPainter {
  const _Slide2CheckoutPhonePainter({required this.isEn});

  final bool isEn;

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      canvas.save();
      canvas.translate(184, 72);

      final outer = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 96, 172),
        const Radius.circular(18),
      );
      canvas.drawRRect(outer, Paint()..color = const Color(0xFF1E293B));
      canvas.drawRRect(
        outer,
        Paint()
          ..color = const Color(0xFF0F172A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(6, 8, 84, 156),
          const Radius.circular(13),
        ),
        Paint()..color = Colors.white,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(6, 8, 84, 52),
          const Radius.circular(13),
        ),
        Paint()..color = AppColors.primary,
      );

      canvas.drawCircle(
        const Offset(48, 30),
        14,
        Paint()..color = const Color(0xFF22C55E),
      );
      final check = Path()
        ..moveTo(42, 30)
        ..lineTo(46, 35)
        ..lineTo(55, 25);
      canvas.drawPath(
        check,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      _drawSceneText(
        canvas,
        isEn ? 'Instant Paid' : 'Lunas Instan',
        const Offset(48, 45),
        fontSize: 8.2,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        textAlign: TextAlign.center,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 72, 64, 8),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFFE2E8F0),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 86, 44, 7),
          const Radius.circular(3.5),
        ),
        Paint()..color = const Color(0xFFF1F5F9),
      );

      final priceBox = RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 102, 64, 24),
        const Radius.circular(6),
      );
      canvas.drawRRect(priceBox, Paint()..color = const Color(0xFFEFF6FF));
      canvas.drawRRect(
        priceBox,
        Paint()
          ..color = const Color(0xFFBFDBFE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      _drawSceneText(
        canvas,
        'Rp 28.000',
        const Offset(48, 107),
        fontSize: 9.2,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
        textAlign: TextAlign.center,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 136, 64, 18),
          const Radius.circular(7),
        ),
        Paint()..color = AppColors.primary,
      );
      _drawSceneText(
        canvas,
        'QRIS OK',
        const Offset(48, 139),
        fontSize: 7.8,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        textAlign: TextAlign.center,
      );

      canvas.restore();
    });
  }

  @override
  bool shouldRepaint(covariant _Slide2CheckoutPhonePainter oldDelegate) {
    return oldDelegate.isEn != isEn;
  }
}

class _Slide2PaymentPillsPainter extends CustomPainter {
  const _Slide2PaymentPillsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _withSceneScale(canvas, size, () {
      _drawChip(canvas, const Offset(46, 36), 74, AppColors.primary, 'QRIS');
      _drawChip(
        canvas,
        const Offset(218, 28),
        90,
        const Color(0xFF22C55E),
        'E-Wallet',
      );
    });
  }

  void _drawChip(
    Canvas canvas,
    Offset origin,
    double width,
    Color dotColor,
    String label,
  ) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width, 28),
      const Radius.circular(14),
    );
    canvas.drawShadow(
      Path()..addRRect(pill),
      const Color(0xFF0F172A).withValues(alpha: 0.1),
      6,
      true,
    );
    canvas.drawRRect(pill, Paint()..color = Colors.white);
    canvas.drawRRect(
      pill,
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(const Offset(15, 14), 5, Paint()..color = dotColor);
    _drawSceneText(
      canvas,
      label,
      const Offset(26, 7),
      fontSize: 10,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF0F172A),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Slide2PaymentPillsPainter oldDelegate) => false;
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
                Center(child: Container(height: 3, color: Colors.white)),
                Center(child: Container(width: 3, color: Colors.white)),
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
