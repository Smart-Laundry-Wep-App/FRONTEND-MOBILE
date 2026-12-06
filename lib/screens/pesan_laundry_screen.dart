import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../services/language_service.dart';
import '../widgets/profile_guard.dart';
import 'order_flow_screens.dart';

class PesanLaundryScreen extends StatefulWidget {
  const PesanLaundryScreen({super.key});

  @override
  State<PesanLaundryScreen> createState() => _PesanLaundryScreenState();
}

class _PesanLaundryScreenState extends State<PesanLaundryScreen> {
  int _selectedStep = 0;

  List<
      ({
        String title,
        String description,
        String infoTitle,
        String durationBadge,
        String infoDetail,
        IconData icon,
      })> get _steps => [
    (
      title: LanguageService.text('Pilih Layanan', 'Select Service'),
      description: LanguageService.text(
        'Pilih layanan laundry sebelum menentukan kategori',
        'Choose a laundry service before picking a category',
      ),
      infoTitle: LanguageService.text(
        'Tahap 1: Pilih Layanan',
        'Step 1: Select Service',
      ),
      durationBadge: LanguageService.text('~30 detik', '~30 sec'),
      infoDetail: LanguageService.text(
        'Tersedia beragam layanan mulai dari Cuci Kering, Cuci Setrika, hingga Express sesuai kebutuhanmu.',
        'Various services available from Dry Wash and Wash & Iron to Express to match your needs.',
      ),
      icon: Icons.checkroom_outlined,
    ),
    (
      title: LanguageService.text(
        'Detail & Jadwal Pesanan',
        'Order Details & Schedule',
      ),
      description: LanguageService.text(
        'Atur jam pickup atau delivery',
        'Set your pickup or delivery time',
      ),
      infoTitle: LanguageService.text(
        'Tahap 2: Detail & Jadwal Pesanan',
        'Step 2: Order Details & Schedule',
      ),
      durationBadge: LanguageService.text('~45 detik', '~45 sec'),
      infoDetail: LanguageService.text(
        'Pilih metode Ambil Sendiri atau Delivery serta atur tanggal dan jam penjemputan/pengantaran.',
        'Choose Self Pickup or Delivery and set your preferred pickup/delivery date and time slot.',
      ),
      icon: Icons.calendar_today_outlined,
    ),
    (
      title: LanguageService.text('Konfirmasi Pesanan', 'Order Confirmation'),
      description: LanguageService.text(
        'Review rincian item laundry',
        'Review your laundry item details',
      ),
      infoTitle: LanguageService.text(
        'Tahap 3: Konfirmasi Pesanan',
        'Step 3: Order Confirmation',
      ),
      durationBadge: LanguageService.text('~20 detik', '~20 sec'),
      infoDetail: LanguageService.text(
        'Periksa metode penimbangan (Timbang Sendiri atau Timbang di Toko), estimasi berat, dan total tagihan.',
        'Review weighing method (Self Weigh or Store Weigh), estimated weight, and total bill.',
      ),
      icon: Icons.fact_check_outlined,
    ),
    (
      title: LanguageService.text('Pembayaran', 'Payment'),
      description: LanguageService.text(
        'QRIS, E-Wallet atau Tunai',
        'QRIS, E-Wallet, or Cash',
      ),
      infoTitle: LanguageService.text(
        'Tahap 4: Pembayaran',
        'Step 4: Payment',
      ),
      durationBadge: LanguageService.text('Instan', 'Instant'),
      infoDetail: LanguageService.text(
        'Bayar praktis melalui QRIS, E-Wallet (Midtrans), atau bayar setelah ditimbang petugas di outlet.',
        'Pay conveniently via QRIS, E-Wallet (Midtrans), or after staff weighs your laundry.',
      ),
      icon: Icons.credit_card_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final steps = _steps;
        final activeInfo = steps[_selectedStep.clamp(0, steps.length - 1)];
        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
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
                            LanguageService.text('Pesan Laundry', 'Order Laundry'),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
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
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Gradient Hero Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1F26A8), Color(0xFF3946D4)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.24),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.local_laundry_service_outlined,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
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
                                        color: Colors.white.withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        LanguageService.text(
                                          'PANDUAN CEPAT',
                                          'QUICK GUIDE',
                                        ),
                                        style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      LanguageService.text(
                                        '4 Langkah Mudah Cuci Bersih',
                                        '4 Easy Steps to Clean Laundry',
                                      ),
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        height: 1.25,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      LanguageService.text(
                                        'Proses cepat, transparan, dan terpantau dari penjemputan hingga selesai.',
                                        'Fast, transparent, and tracked from pickup to completion.',
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 10.5,
                                        color: Colors.white.withValues(alpha: 0.88),
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Section Header
                        Row(
                          children: [
                            Text(
                              LanguageService.text('Alur Pemesanan', 'Order Flow'),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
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
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                LanguageService.text('4 Tahap', '4 Steps'),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              LanguageService.text(
                                'Ketuk tahap untuk info',
                                'Tap step for info',
                              ),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // 4 Interactive Step Cards
                        ...List.generate(steps.length, (index) {
                          final step = steps[index];
                          final isSelected = index == _selectedStep;
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: index == steps.length - 1 ? 0 : 10,
                            ),
                            child: InkWell(
                              onTap: () => setState(() => _selectedStep = index),
                              borderRadius: BorderRadius.circular(14),
                              child: _OrderStepCard(
                                number: index + 1,
                                title: step.title,
                                description: step.description,
                                icon: step.icon,
                                selected: isSelected,
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 16),

                        // Info card for selected step
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFC7D2FE),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.info_outline_rounded,
                                  color: Colors.white,
                                  size: 18,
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
                                        Expanded(
                                          child: Text(
                                            activeInfo.infoTitle,
                                            style: const TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textDark,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            activeInfo.durationBadge,
                                            style: const TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      activeInfo.infoDetail,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 11,
                                        color: Color(0xFF475569),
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

                // Sticky Bottom CTA
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => _openOrderStep(0),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            LanguageService.text('Mulai Pesan', 'Start Order'),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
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

  Future<void> _openOrderStep(int index) async {
    final canOrder = await ProfileGuardHelper.ensureProfileComplete(context);
    if (!canOrder || !mounted) return;
    final order = LaundryOrderDraft();
    final Widget page = switch (index) {
      0 => OrderServiceSelectionScreen(order: order),
      1 => OrderDetailsScreen(order: order),
      2 => OrderConfirmationScreen(order: order),
      _ => OrderPaymentScreen(order: order),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}

class _OrderStepCard extends StatelessWidget {
  const _OrderStepCard({
    required this.number,
    required this.title,
    required this.description,
    required this.icon,
    required this.selected,
  });

  final int number;
  final String title;
  final String description;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
          width: selected ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: selected ? 0.06 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.primary : const Color(0xFFF1F5F9),
            ),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
