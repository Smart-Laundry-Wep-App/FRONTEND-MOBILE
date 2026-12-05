import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../models/laundry_models.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/custom_icons.dart';
import 'dashboard_screen.dart';
import 'jam_operasional_screen.dart';
import 'profile_screen.dart';
import 'riwayat_pesanan_screen.dart';

class ServiceItemData {
  final String title;
  final String description;
  final String priceText;
  final Widget icon;

  const ServiceItemData({
    required this.title,
    required this.description,
    required this.priceText,
    required this.icon,
  });
}

class InfoLayananScreen extends StatefulWidget {
  const InfoLayananScreen({super.key});

  @override
  State<InfoLayananScreen> createState() => _InfoLayananScreenState();
}

class _InfoLayananScreenState extends State<InfoLayananScreen> {
  List<LaundryServiceModel>? _apiServices;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await ApiService.instance.fetchServices(activeOnly: true);
      if (!mounted) return;
      setState(() {
        _apiServices = list;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  Widget _iconForName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('selimut')) {
      return const BlanketIcon(size: 28, color: AppColors.primary);
    }
    if (lower.contains('bed') || lower.contains('sprei')) {
      return const BedCoverIcon(size: 28, color: AppColors.primary);
    }
    if (lower.contains('boneka')) {
      return const TeddyBearIcon(size: 28, color: AppColors.primary);
    }
    if (lower.contains('sepatu')) {
      return const ShoeIcon(size: 28, color: AppColors.primary);
    }
    if (lower.contains('wenter') || lower.contains('jas')) {
      return const PantsIcon(size: 28, color: AppColors.primary);
    }
    return const WashingMachineIcon(size: 28, color: AppColors.primary);
  }

  String _formatRupiah(int amount) {
    final digits = amount.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromRight = digits.length - i;
      buf.write(digits[i]);
      if (fromRight > 1 && fromRight % 3 == 1) buf.write('.');
    }
    return 'Rp $buf';
  }

  List<ServiceItemData> get _services {
    final rows = _apiServices;
    if (rows != null && rows.isNotEmpty) {
      return rows
          .map(
            (s) => ServiceItemData(
              title: s.name,
              description: s.description.isNotEmpty
                  ? s.description
                  : '${s.category} • Estimasi ${s.estimatedHours} jam',
              priceText: '${_formatRupiah(s.price)}/${s.unit}',
              icon: _iconForName(s.name),
            ),
          )
          .toList();
    }
    return const [];
  }

  void _onBottomNavTap(int index) {
    if (index == 1) return;
    if (index == 0) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const RiwayatPesananScreen()),
      );
    } else if (index == 2) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    } else if (index == 3) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const JamOperasionalScreen()),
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
        final services = _services;
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                // Top Header: Back Button + Title
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 14.0,
                  ),
                  child: Row(
                    children: [
                      CircleBackButton(onTap: _onKembali),
                      Expanded(
                        child: Center(
                          child: Text(
                            LanguageService.tr('srv_title'),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _isLoading ? null : _loadServices,
                        icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),

                // Services List
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(color: AppColors.primary),
                        )
                      : _errorMessage != null && services.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.cloud_off_rounded,
                                      size: 48,
                                      color: AppColors.textMuted,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _errorMessage!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12.5,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ElevatedButton(
                                      onPressed: _loadServices,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: Text(LanguageService.text('Coba Lagi', 'Retry')),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadServices,
                              color: AppColors.primary,
                              child: ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20.0,
                                  vertical: 8.0,
                                ),
                                itemCount: services.length + 1,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  if (index == services.length) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8.0, bottom: 16.0),
                                      child: ElevatedButton(
                                        onPressed: _onKembali,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(25),
                                          ),
                                          minimumSize: const Size(double.infinity, 44),
                                        ),
                                        child: Text(
                                          LanguageService.tr('srv_back'),
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  final item = services[index];
                                  return Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.cardBorder,
                                        width: 1.2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.02),
                                          blurRadius: 5,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14.0,
                                      vertical: 11.0,
                                    ),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 38,
                                          height: 38,
                                          child: Center(child: item.icon),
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
                                                      item.title,
                                                      style: const TextStyle(
                                                        fontFamily: 'Poppins',
                                                        fontSize: 12.5,
                                                        fontWeight: FontWeight.w700,
                                                        color: AppColors.textDark,
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    item.priceText,
                                                    style: const TextStyle(
                                                      fontFamily: 'Poppins',
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.primary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                item.description,
                                                style: const TextStyle(
                                                  fontFamily: 'Poppins',
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w400,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                ),

                // Bottom Navigation Bar
                AppBottomNavBar(
                  currentIndex: 1,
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
