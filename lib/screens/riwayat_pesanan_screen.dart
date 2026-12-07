import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../models/laundry_models.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/custom_icons.dart';
import 'dashboard_screen.dart';
import 'gps_tracking_screen.dart';
import 'info_layanan_screen.dart';
import 'jam_operasional_screen.dart';
import 'login_screen.dart';
import 'order_flow_screens.dart';
import 'profile_screen.dart';

class RiwayatPesananScreen extends StatefulWidget {
  const RiwayatPesananScreen({super.key});

  @override
  State<RiwayatPesananScreen> createState() => _RiwayatPesananScreenState();
}

class _RiwayatPesananScreenState extends State<RiwayatPesananScreen> {
  int _selectedFilterIndex = 0; // 0: Semua, 1: Berlangsung, 2: Selesai
  String _selectedMonth = 'Semua Bulan';
  bool _isLoading = true;
  String? _errorMessage;
  List<OrderModel> _orders = [];

  List<String> get _filters => [
    LanguageService.instance.t('Semua', 'All'),
    LanguageService.tr('hist_tab_active'),
    LanguageService.tr('hist_tab_done'),
  ];

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    if (!await ApiService.instance.hasSession) {
      if (!mounted) return;
      setState(() {
        _orders = [];
        _isLoading = false;
        _errorMessage = LanguageService.text(
          'Silakan masuk terlebih dahulu untuk melihat riwayat pesanan Anda.',
          'Please sign in first to view your order history.',
        );
      });
      return;
    }

    try {
      final statusParam = switch (_selectedFilterIndex) {
        1 => 'Berlangsung',
        2 => 'Selesai',
        _ => null,
      };
      final monthParam = _selectedMonth == 'Semua Bulan' ? null : _selectedMonth;
      final fetched = await ApiService.instance.fetchOrderModels(
        status: statusParam,
        month: monthParam,
      );
      if (!mounted) return;
      setState(() {
        _orders = fetched;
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
        _errorMessage = LanguageService.text(
          'Gagal memuat riwayat pesanan: $e',
          'Failed to load order history: $e',
        );
      });
    }
  }

  List<OrderModel> get _filteredOrders {
    if (_selectedFilterIndex == 1) {
      return _orders.where((o) => o.isOngoing).toList();
    } else if (_selectedFilterIndex == 2) {
      return _orders.where((o) => !o.isOngoing).toList();
    }
    return _orders;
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

  void _onBottomNavTap(int index) {
    if (index == 0) return;
    if (index == 1) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const InfoLayananScreen()),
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

  String _localizedMonth(String month) {
    if (month == 'Semua Bulan') {
      return LanguageService.text('Semua Bulan', 'All Months');
    }
    if (!LanguageService.instance.isEnglish) return month;
    return month.replaceAll('Okt ', 'Oct ').replaceAll('Agt ', 'Aug ');
  }

  void _selectDateFilter() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final months = [
          'Semua Bulan',
          'Des 2026',
          'Nov 2026',
          'Okt 2026',
          'Sep 2026',
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  LanguageService.text('Pilih Bulan', 'Select Month'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                ...months.map((m) {
                  final isSelected = m == _selectedMonth;
                  return ListTile(
                    title: Text(
                      _localizedMonth(m),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? AppColors.primary : AppColors.textDark,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check, color: AppColors.primary)
                        : null,
                    onTap: () {
                      setState(() {
                        _selectedMonth = m;
                      });
                      Navigator.pop(ctx);
                      _loadOrders();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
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

  void _openPaymentForOrder(OrderModel order) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => StoreWeighingInvoiceScreen(
              orderCode: order.orderCode,
              initialOrder: order,
            ),
          ),
        )
        .then((_) => _loadOrders());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final media = MediaQuery.of(context);
        final screenWidth = media.size.width;
        final scale = (screenWidth / 375).clamp(1.0, 1.25);
        final horizontalPadding = (screenWidth * 0.05).clamp(16.0, 24.0);

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                // Top Header: Back Button + Title
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: 14.0,
                  ),
                  child: Row(
                    children: [
                      CircleBackButton(onTap: _onKembali),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Text(
                          LanguageService.tr('hist_title'),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: (20.0 * scale).clamp(20.0, 23.0),
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _isLoading ? null : _loadOrders,
                        icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
                        tooltip: LanguageService.text('Muat ulang', 'Refresh'),
                      ),
                    ],
                  ),
                ),

                // Scrollable Content
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadOrders,
                    color: AppColors.primary,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),

                          // Filter Tabs: Semua | Berlangsung | Selesai
                          Row(
                            children: List.generate(_filters.length, (index) {
                              final isSelected = _selectedFilterIndex == index;
                              return Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedFilterIndex = index;
                                    });
                                    _loadOrders();
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: (20.0 * scale).clamp(18.0, 26.0),
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected ? AppColors.primary : Colors.white,
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                        color: AppColors.primary,
                                        width: 1.3,
                                      ),
                                    ),
                                    child: Text(
                                      _filters[index],
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: (12.0 * scale).clamp(12.0, 13.5),
                                        fontWeight: FontWeight.w700,
                                        color: isSelected ? Colors.white : AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 18),

                          // Filter Tanggal Card
                          GestureDetector(
                            onTap: _selectDateFilter,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFF1F3F7),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        LanguageService.text(
                                          'Filter Tanggal',
                                          'Date Filter',
                                        ),
                                        style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _localizedMonth(_selectedMonth),
                                        style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 24,
                                    color: Color(0xFFCBD5E1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          if (_isLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 48),
                              child: Center(
                                child: CircularProgressIndicator(color: AppColors.primary),
                              ),
                            )
                          else if (_errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: Center(
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.cloud_off_rounded,
                                      size: 44,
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
                                      onPressed: AuthService.instance.isLoggedIn
                                          ? _loadOrders
                                          : () async {
                                              final loggedIn =
                                                  await Navigator.of(
                                                    context,
                                                  ).push<bool>(
                                                    MaterialPageRoute<bool>(
                                                      builder: (_) =>
                                                          const LoginScreen(
                                                            returnOnSuccess:
                                                                true,
                                                          ),
                                                    ),
                                                  );
                                              if (loggedIn == true &&
                                                  mounted) {
                                                _loadOrders();
                                              }
                                            },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: Text(
                                        AuthService.instance.isLoggedIn
                                            ? LanguageService.text(
                                                'Coba Lagi',
                                                'Retry',
                                              )
                                            : LanguageService.text(
                                                'Masuk Akun',
                                                'Sign In',
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (_filteredOrders.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.inbox_outlined,
                                      size: 48,
                                      color: AppColors.textMuted,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      LanguageService.text(
                                        'Tidak ada pesanan pada kategori ini',
                                        'No orders in this category',
                                      ),
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12.5,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ..._filteredOrders.map((order) {
                              return _buildOrderCard(order, scale);
                            }),

                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ),

                // Bottom Navigation Bar
                AppBottomNavBar(
                  currentIndex: 0,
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

  Widget _buildOrderCard(OrderModel order, double scale) {
    final isBerlangsung = order.isOngoing;
    final needsPayment =
        order.mobilePaymentStatus != 'paid' && order.totalAmount > 0 && isBerlangsung;

    return GestureDetector(
      onTap: () {
        Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (_) => GpsTrackingScreen(orderCode: order.orderCode),
              ),
            )
            .then((_) => _loadOrders());
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF1F3F7), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${order.orderCode}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: (14.0 * scale).clamp(14.0, 16.0),
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.serviceDisplayName,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: (13.0 * scale).clamp(13.0, 15.0),
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.totalAmount > 0
                            ? '${order.date} • ${_formatRupiah(order.totalAmount)} • ${order.paymentStatus}'
                            : '${order.date} • ${order.weighingMethod == 'store' ? LanguageService.text('Menunggu Penimbangan', 'Awaiting Weighing') : order.paymentStatus}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: (11.5 * scale).clamp(11.5, 13.0),
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isBerlangsung ? Colors.white : const Color(0xFF4C9A2A),
                    borderRadius: BorderRadius.circular(20),
                    border: isBerlangsung
                        ? Border.all(color: AppColors.primary, width: 1.2)
                        : null,
                  ),
                  child: Text(
                    order.status,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: isBerlangsung ? AppColors.primary : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            if (needsPayment) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _openPaymentForOrder(order),
                  icon: const Icon(Icons.payment_rounded, size: 16),
                  label: Text(
                    LanguageService.text('Bayar Tagihan', 'Pay Invoice'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
