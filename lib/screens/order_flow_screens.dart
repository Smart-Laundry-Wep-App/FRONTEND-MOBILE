import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/colors.dart';
import '../models/laundry_models.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../widgets/custom_icons.dart';
import 'dashboard_screen.dart';
import 'midtrans_webview_screen.dart';

enum WeighingMethod { self, store }

class LaundryOrderDraft {
  String? serviceId;
  String service = 'Cuci Kering';
  String? unitOverride;
  int? priceOverride;
  int? estimatedHoursOverride;
  int discountAmount = 0;
  String? promoCode;
  bool delivery = false;
  WeighingMethod weighingMethod = WeighingMethod.self;
  double quantity = 1.0;
  DateTime pickupDate = DateTime.now();
  String pickupTime = '06.00 - 10.00';
  String paymentMethod = 'QRIS';

  /// Diisi setelah pesanan dibuat di backend, dipakai untuk membuat tagihan
  /// Midtrans dan mengecek status pembayaran.
  String? orderCode;

  bool get isStoreWeighing => weighingMethod == WeighingMethod.store;
  String get weighingMethodCode => isStoreWeighing ? 'store' : 'self';
  String get weighingMethodLabel => isStoreWeighing
      ? LanguageService.text('Timbang di Toko', 'Weigh at Store')
      : LanguageService.text('Timbang Sendiri', 'Self Weigh');

  bool get isKiloService =>
      unitOverride == 'kg' ||
      service == 'Cuci Kering' ||
      service == 'Cuci Express' ||
      service.toLowerCase().contains('setrika') ||
      service.toLowerCase().contains('kiloan');
  String get unit => unitOverride ?? (isKiloService ? 'kg' : 'pcs');

  String get estimatedDurationLabel {
    if (estimatedHoursOverride != null) {
      if (estimatedHoursOverride! < 24) {
        return LanguageService.text(
          'Estimasi $estimatedHoursOverride Jam',
          'Est. $estimatedHoursOverride Hours',
        );
      }
      final days = (estimatedHoursOverride! / 24).ceil();
      return LanguageService.text('Estimasi $days Hari', 'Est. $days Days');
    }
    return switch (service) {
      'Cuci Express' => LanguageService.text('Estimasi 6 Jam', 'Est. 6 Hours'),
      'Cuci Kering' => LanguageService.text('Estimasi 2 Hari', 'Est. 2 Days'),
      'Cuci Selimut' ||
      'Cuci Bed Cover' ||
      'Cuci Boneka' ||
      'Cuci Sepatu' => LanguageService.text('Estimasi 2-3 Hari', 'Est. 2-3 Days'),
      'Wenter Pakaian' => LanguageService.text('Estimasi 3 Hari', 'Est. 3 Days'),
      _ => LanguageService.text('Estimasi 2 Hari', 'Est. 2 Days'),
    };
  }

  int get pricePerUnit =>
      priceOverride ??
      switch (service) {
        'Cuci Kering' => 10000,
        'Cuci Express' => 15000,
        'Cuci Selimut' => 25000,
        'Cuci Bed Cover' => 35000,
        'Cuci Boneka' => 20000,
        'Cuci Sepatu' => 30000,
        'Wenter Pakaian' => 25000,
        _ => 10000,
      };

  String get quantityLabel {
    // Tampilkan format desimal rapi (misal 1.2 kg atau 1 kg jika bulat)
    final formatted = quantity % 1 == 0
        ? quantity.toInt().toString()
        : quantity.toStringAsFixed(1).replaceAll('.', ',');
    return '$formatted $unit';
  }

  String get quantitySummaryLabel => isKiloService
      ? LanguageService.text('Berat Total', 'Total Weight')
      : LanguageService.text('Jumlah Item', 'Item Count');
  String get priceLabel => 'Rp ${_formatCurrency(pricePerUnit)}/$unit';
  int get subtotal => (quantity * pricePerUnit).round();
  int get total => (subtotal - discountAmount).clamp(0, subtotal);

  String get localizedServiceName {
    if (!LanguageService.instance.isEnglish) return service;
    return switch (service) {
      'Cuci Kering' => 'Dry Wash',
      'Cuci Express' => 'Express Wash',
      'Cuci Selimut' => 'Blanket Wash',
      'Cuci Bed Cover' => 'Bed Cover Wash',
      'Cuci Boneka' => 'Plush Toy Wash',
      'Cuci Sepatu' => 'Shoe Wash',
      'Wenter Pakaian' => 'Fabric Dyeing',
      _ => service,
    };
  }

  String get serviceDisplayName => service == 'Cuci Kering'
      ? '$localizedServiceName - ${LanguageService.text('Reguler', 'Regular')}'
      : localizedServiceName;
}

class OrderServiceSelectionScreen extends StatefulWidget {
  const OrderServiceSelectionScreen({super.key, required this.order});

  final LaundryOrderDraft order;

  @override
  State<OrderServiceSelectionScreen> createState() =>
      _OrderServiceSelectionScreenState();
}

class _OrderServiceSelectionScreenState
    extends State<OrderServiceSelectionScreen> {
  List<LaundryServiceModel>? _apiServices;
  String _searchQuery = '';
  int _selectedFilter = 0; // 0: Semua, 1: Kiloan & Harian, 2: Satuan & Khusus

  @override
  void initState() {
    super.initState();
    _loadServicesFromBackend();
  }

  Future<void> _loadServicesFromBackend() async {
    try {
      final list = await ApiService.instance.fetchServices(activeOnly: true);
      if (mounted && list.isNotEmpty) {
        setState(() {
          _apiServices = list;
          final current =
              list.where((s) => s.name == widget.order.service).firstOrNull;
          if (current != null) {
            widget.order.serviceId = current.id;
            widget.order.unitOverride = current.unit;
            widget.order.priceOverride = current.price;
            widget.order.estimatedHoursOverride = current.estimatedHours;
          }
        });
      }
    } catch (_) {
      // Gunakan daftar default bila backend belum aktif (termasuk saat widget test)
    }
  }

  String _durationText(int? hours) {
    final h = hours ?? 48;
    if (h < 24) {
      return LanguageService.text('$h Jam', '$h Hours');
    }
    final days = (h / 24).ceil();
    if (days <= 1) {
      return LanguageService.text('1 Hari', '1 Day');
    }
    if (days == 2) {
      return LanguageService.text('1–2 Hari', '1–2 Days');
    }
    return LanguageService.text('$days Hari', '$days Days');
  }

  List<
      ({
        String? id,
        String name,
        String label,
        String description,
        String category,
        String? unit,
        int? price,
        int? hours,
      })> get _services {
    final rows = _apiServices;
    if (rows != null && rows.isNotEmpty) {
      return rows
          .map(
            (s) => (
              id: s.id,
              name: s.name,
              label: s.name,
              description: s.description.isNotEmpty
                  ? s.description
                  : '${s.category} • Rp ${s.price}/${s.unit}',
              category: s.category,
              unit: s.unit,
              price: s.price,
              hours: s.estimatedHours,
            ),
          )
          .toList();
    }
    return [
      (
        id: null,
        name: 'Cuci Kering',
        label: LanguageService.text('Cuci Kering', 'Dry Wash'),
        description: LanguageService.text(
          'Pakaian bersih dan kering terkontrol, siap digunakan.',
          'Clean and dry clothes, ready to wear.',
        ),
        category: 'Kiloan',
        unit: 'kg',
        price: 10000,
        hours: 48,
      ),
      (
        id: null,
        name: 'Cuci Express',
        label: LanguageService.text('Cuci Express', 'Express Wash'),
        description: LanguageService.text(
          'Laundry cepat untuk kebutuhan mendesak.',
          'Fast laundry for urgent needs.',
        ),
        category: 'Express',
        unit: 'kg',
        price: 15000,
        hours: 6,
      ),
      (
        id: null,
        name: 'Cuci Selimut',
        label: LanguageService.text('Cuci Selimut', 'Blanket Wash'),
        description: LanguageService.text(
          'Selimut bersih, lembut, dan bebas tungau.',
          'Clean, soft, and comfortable blankets.',
        ),
        category: 'Satuan',
        unit: 'pcs',
        price: 25000,
        hours: 48,
      ),
      (
        id: null,
        name: 'Cuci Bed Cover',
        label: LanguageService.text('Cuci Bed Cover', 'Bed Cover Wash'),
        description: LanguageService.text(
          'Perlengkapan tidur bersih dan segar maksimal.',
          'Clean and fresh bedding.',
        ),
        category: 'Satuan',
        unit: 'pcs',
        price: 35000,
        hours: 48,
      ),
      (
        id: null,
        name: 'Cuci Boneka',
        label: LanguageService.text('Cuci Boneka', 'Plush Toy Wash'),
        description: LanguageService.text(
          'Boneka bersih, wangi, dan nyaman dipeluk.',
          'Clean and huggable plush toys.',
        ),
        category: 'Khusus',
        unit: 'pcs',
        price: 20000,
        hours: 48,
      ),
      (
        id: null,
        name: 'Cuci Sepatu',
        label: LanguageService.text('Cuci Sepatu', 'Shoe Wash'),
        description: LanguageService.text(
          'Sepatu bersih dengan perawatan bahan tepat.',
          'Clean shoes with proper care.',
        ),
        category: 'Khusus',
        unit: 'pasang',
        price: 30000,
        hours: 48,
      ),
      (
        id: null,
        name: 'Wenter Pakaian',
        label: LanguageService.text('Wenter Pakaian', 'Fabric Dyeing'),
        description: LanguageService.text(
          'Segarkan warna pakaian favoritmu agar tampak seperti baru.',
          'Refresh the color of your favorite clothes.',
        ),
        category: 'Khusus',
        unit: 'pcs',
        price: 25000,
        hours: 72,
      ),
    ];
  }

  void _continue() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderCategoryScreen(order: widget.order),
      ),
    );
  }

  Widget _serviceIcon(String name, Color color) {
    final lower = name.toLowerCase();
    if (lower.contains('selimut')) return BlanketIcon(size: 22, color: color);
    if (lower.contains('bed') || lower.contains('karpet')) {
      return BedCoverIcon(size: 22, color: color);
    }
    if (lower.contains('boneka')) return TeddyBearIcon(size: 22, color: color);
    if (lower.contains('sepatu')) return ShoeIcon(size: 22, color: color);
    if (lower.contains('wenter') || lower.contains('jas')) {
      return PantsIcon(size: 22, color: color);
    }
    return WashingMachineIcon(size: 22, color: color);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final allServices = _services;
        final filtered = allServices.where((s) {
          final isKilo = (s.unit ?? 'kg').toLowerCase() == 'kg';
          if (_selectedFilter == 1 && !isKilo) return false;
          if (_selectedFilter == 2 && isKilo) return false;
          if (_searchQuery.trim().isNotEmpty) {
            final q = _searchQuery.trim().toLowerCase();
            return s.label.toLowerCase().contains(q) ||
                s.description.toLowerCase().contains(q);
          }
          return true;
        }).toList();

        final activeService = allServices
            .where((s) => s.name == widget.order.service)
            .firstOrNull;

        return _OrderStepScaffold(
          title: LanguageService.text('Pilih Layanan', 'Select Service'),
          subtitle: LanguageService.text('Langkah 1 dari 4', 'Step 1 of 4'),
          currentStep: 1,
          helpMessage: LanguageService.text(
            'Pilih salah satu layanan laundry yang sesuai dengan jenis cucian Anda.',
            'Select one laundry service that matches your laundry items.',
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (activeService != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFDCE4FF)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${activeService.label} • Rp ${_formatCurrency(activeService.price ?? widget.order.pricePerUnit)}/${activeService.unit ?? 'kg'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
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
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _durationText(activeService.hours),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      LanguageService.text(
                        'Layanan Terpilih:',
                        'Selected Service:',
                      ),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      widget.order.localizedServiceName,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              _ContinueButton(
                label: LanguageService.text('Lanjut', 'Continue'),
                pill: true,
                showArrow: true,
                onPressed: _continue,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Bar
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      size: 19,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        onChanged: (val) => setState(() => _searchQuery = val),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          color: AppColors.textDark,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: LanguageService.text(
                            'Cari layanan laundry...',
                            'Search laundry service...',
                          ),
                          hintStyle: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChipPill(
                      label: LanguageService.text('Semua', 'All'),
                      selected: _selectedFilter == 0,
                      onTap: () => setState(() => _selectedFilter = 0),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipPill(
                      label: LanguageService.text(
                        'Kiloan & Harian',
                        'Kilo & Daily',
                      ),
                      selected: _selectedFilter == 1,
                      onTap: () => setState(() => _selectedFilter = 1),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipPill(
                      label: LanguageService.text(
                        'Satuan & Khusus',
                        'Per Item & Special',
                      ),
                      selected: _selectedFilter == 2,
                      onTap: () => setState(() => _selectedFilter = 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    LanguageService.text(
                      'MENAMPILKAN ${filtered.length} LAYANAN',
                      'SHOWING ${filtered.length} SERVICES',
                    ),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    LanguageService.text('Pilih 1 layanan', 'Pick 1 service'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              for (var index = 0; index < filtered.length; index++) ...[
                _buildServiceCard(filtered[index]),
                if (index < filtered.length - 1) const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildServiceCard(
    ({
      String? id,
      String name,
      String label,
      String description,
      String category,
      String? unit,
      int? price,
      int? hours,
    }) service,
  ) {
    final selected = widget.order.service == service.name;

    return Material(
      key: Key('service-option-${service.name}'),
      color: selected ? const Color(0xFFF6F8FF) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => setState(() {
          widget.order.serviceId = service.id;
          widget.order.service = service.name;
          widget.order.unitOverride = service.unit;
          widget.order.priceOverride = service.price;
          widget.order.estimatedHoursOverride = service.hours;
        }),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _serviceIcon(
                  service.name,
                  selected ? Colors.white : AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            service.label,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _durationText(service.hours),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      service.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: AppColors.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.primary : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? AppColors.primary
                        : const Color(0xFFCBD5E1),
                    width: 1.6,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderCategoryScreen extends StatefulWidget {
  const OrderCategoryScreen({super.key, required this.order});

  final LaundryOrderDraft order;

  @override
  State<OrderCategoryScreen> createState() => _OrderCategoryScreenState();
}

class _OrderCategoryScreenState extends State<OrderCategoryScreen> {
  void _continue() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailsScreen(order: widget.order),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final isDelivery = widget.order.delivery;
        final isExpress =
            widget.order.service.toLowerCase().contains('express');

        return _OrderStepScaffold(
          title: LanguageService.text('Pilih Kategori', 'Select Category'),
          subtitle: LanguageService.text('Langkah 2 dari 4', 'Step 2 of 4'),
          currentStep: 2,
          helpMessage: LanguageService.text(
            'Pilih Ambil Sendiri jika ingin mengantar & mengambil di outlet, atau Delivery agar kurir menjemput ke alamat Anda.',
            'Choose Self Pickup to drop off/collect at the outlet, or Delivery for courier service.',
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      LanguageService.text(
                        'Kategori dipilih:',
                        'Selected category:',
                      ),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          isDelivery
                              ? 'Delivery'
                              : LanguageService.text(
                                  'Ambil Sendiri',
                                  'Self Pickup',
                                ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const Text(
                          ' · ',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                        Text(
                          isDelivery
                              ? LanguageService.text(
                                  'Kurir Tersedia',
                                  'Courier Ready',
                                )
                              : LanguageService.text(
                                  'Rp 0 (Gratis)',
                                  'Rp 0 (Free)',
                                ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _ContinueButton(
                label: LanguageService.text('Lanjut', 'Continue'),
                pill: true,
                showArrow: true,
                onPressed: _continue,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Selected Service Banner Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: WashingMachineIcon(
                          size: 22,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            LanguageService.text(
                              'Layanan Terpilih',
                              'Selected Service',
                            ),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  widget.order.localizedServiceName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isExpress ? 'Express' : 'Reguler',
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF15803D),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFF1F5F9),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        LanguageService.text('Ubah', 'Change'),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _SectionTitle(
                LanguageService.text(
                  'Metode Penyerahan Cucian',
                  'Laundry Handover Method',
                ),
                fontSize: 14.5,
              ),
              const SizedBox(height: 2),
              Text(
                LanguageService.text(
                  'Pilih cara pengantaran & pengambilan pakaianmu',
                  'Choose how to drop off & collect your laundry',
                ),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),

              _CategoryMethodCard(
                selected: !isDelivery,
                icon: Icons.storefront_rounded,
                title: LanguageService.text('Ambil Sendiri', 'Self Pickup'),
                badgeText: LanguageService.text('Gratis Ongkir', 'Free Shipping'),
                badgeBg: const Color(0xFFDCFCE7),
                badgeColor: const Color(0xFF15803D),
                subtitle: LanguageService.text(
                  'Antar & ambil langsung di outlet laundry pilihanmu',
                  'Drop off & pick up directly at your chosen laundry outlet',
                ),
                onTap: () => setState(() => widget.order.delivery = false),
              ),
              const SizedBox(height: 12),

              _CategoryMethodCard(
                selected: isDelivery,
                icon: Icons.delivery_dining_rounded,
                title: 'Delivery',
                badgeText: LanguageService.text(
                  'Praktis • 30–60 mnt',
                  'Convenient • 30–60 min',
                ),
                badgeBg: const Color(0xFFFEF3C7),
                badgeColor: const Color(0xFFB45309),
                subtitle: LanguageService.text(
                  'Kurir kami jemput & antar cucian langsung ke lokasimu',
                  'Our courier picks up & delivers laundry straight to you',
                ),
                onTap: () => setState(() => widget.order.delivery = true),
              ),
              const SizedBox(height: 16),

              // Dynamic Context Info Card
              if (!isDelivery)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF16A34A),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                LanguageService.text(
                                  'Info Outlet Terdekat',
                                  'Nearest Outlet Info',
                                ),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF2FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Malang',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 17,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'SCA Smart Laundry Outlet Malang',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                Text(
                                  LanguageService.text(
                                    'Antar langsung cucian sesuai jam operasional outlet',
                                    'Drop off laundry during outlet operating hours',
                                  ),
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 16,
                                color: Color(0xFF16A34A),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                LanguageService.text(
                                  'Jam Operasional',
                                  'Operating Hours',
                                ),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const Text(
                            '06.00 – 21.00 WIB',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                LanguageService.text(
                                  'Detail Layanan Kurir',
                                  'Courier Service Details',
                                ),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              LanguageService.text(
                                'Tersedia Sekarang',
                                'Available Now',
                              ),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            size: 17,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  LanguageService.text(
                                    'Jangkauan Area Malang Raya',
                                    'Malang Raya Coverage Area',
                                  ),
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                Text(
                                  LanguageService.text(
                                    'Kurir akan menjemput sesuai alamat pada profil akunmu',
                                    'Courier will pick up from the address in your profile',
                                  ),
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 16,
                                color: Color(0xFFD97706),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                LanguageService.text(
                                  'Biaya Antar-Jemput',
                                  'Pickup & Delivery Fee',
                                ),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            LanguageService.text('Gratis', 'Free'),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.order});

  final LaundryOrderDraft order;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  late final TextEditingController _qtyController;

  @override
  void initState() {
    super.initState();
    _qtyController = TextEditingController(
      text: widget.order.quantity % 1 == 0
          ? widget.order.quantity.toInt().toString()
          : widget.order.quantity.toStringAsFixed(1).replaceAll('.', ','),
    );
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _onQtyChanged(String value) {
    final clean = value.replaceAll(',', '.').trim();
    final parsed = double.tryParse(clean);
    if (parsed != null && parsed > 0) {
      setState(() {
        widget.order.quantity = parsed;
      });
    }
  }

  void _updateQuantity(double newQty) {
    if (newQty < 0.1) return;
    final rounded = double.parse(newQty.toStringAsFixed(1));
    setState(() {
      widget.order.quantity = rounded;
      _qtyController.text = rounded % 1 == 0
          ? rounded.toInt().toString()
          : rounded.toStringAsFixed(1).replaceAll('.', ',');
    });
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: widget.order.pickupDate,
      firstDate: DateTime(2026),
      lastDate: DateTime(2030),
    );
    if (date != null) {
      setState(() => widget.order.pickupDate = date);
    }
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 6, minute: 0),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textDark,
              surface: Colors.white,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: Colors.white,
              dialBackgroundColor: AppColors.inputFill,
              dialHandColor: AppColors.primary,
              hourMinuteColor: AppColors.inputFill,
              hourMinuteTextColor: AppColors.primary,
              dayPeriodColor: const Color(0xFFE9EAFE),
              dayPeriodTextColor: AppColors.primary,
              entryModeIconColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (time != null) {
      final endHour = (time.hour + 4) % 24;
      setState(() {
        widget.order.pickupTime =
            '${_formatTime(time.hour)} - ${_formatTime(endHour)}';
      });
    }
  }

  String _formatTime(int hour) => '${hour.toString().padLeft(2, '0')}.00';

  void _continue() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderConfirmationScreen(order: widget.order),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final isStoreWeighing = widget.order.isStoreWeighing;
        return _OrderStepScaffold(
          title: LanguageService.text('Detail Pesanan', 'Order Details'),
          subtitle: LanguageService.text('Langkah 3 dari 4', 'Step 3 of 4'),
          currentStep: 3,
          helpMessage: LanguageService.text(
            'Pilih metode penimbangan dan tentukan jadwal pengambilan atau penjemputan cucian.',
            'Choose the weighing method and set your pickup/delivery schedule.',
          ),
          bottom: _ContinueButton(
            label: LanguageService.text('Lanjut', 'Continue'),
            pill: true,
            showArrow: true,
            onPressed: _continue,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(
                LanguageService.text('Detail Layanan', 'Service Details'),
                fontSize: 15,
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.order.serviceDisplayName,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.order.priceLabel,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF1FD),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.order.estimatedDurationLabel,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _SectionTitle(
                LanguageService.text(
                  'Metode Penimbangan',
                  'Weighing Method',
                ),
                fontSize: 15,
              ),
              const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _WeighingMethodCard(
                        key: const Key('weighing-method-self'),
                        selected: !isStoreWeighing,
                        icon: Icons.shopping_bag_outlined,
                        title: LanguageService.text(
                          'Timbang Sendiri',
                          'Self Weigh',
                        ),
                        subtitle: LanguageService.text(
                          'Input perkiraan berat',
                          'Enter estimated weight',
                        ),
                        onTap: () => setState(
                          () => widget.order.weighingMethod =
                              WeighingMethod.self,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _WeighingMethodCard(
                        key: const Key('weighing-method-store'),
                        selected: isStoreWeighing,
                        icon: Icons.storefront_outlined,
                        title: LanguageService.text(
                          'Timbang di Toko',
                          'Weigh at Store',
                        ),
                        subtitle: LanguageService.text(
                          'Dihitung oleh petugas',
                          'Calculated by staff',
                        ),
                        onTap: () => setState(
                          () => widget.order.weighingMethod =
                              WeighingMethod.store,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (!isStoreWeighing) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: _SectionTitle(
                        widget.order.isKiloService
                            ? LanguageService.text(
                                'Jumlah Berat',
                                'Total Weight',
                              )
                            : LanguageService.text('Jumlah Item', 'Item Count'),
                        fontSize: 15,
                      ),
                    ),
                    Container(
                      width: 64,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.primary,
                          width: 1.3,
                        ),
                      ),
                      child: TextField(
                        controller: _qtyController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          border: InputBorder.none,
                        ),
                        onChanged: _onQtyChanged,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.order.unit,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _QuantityButton(
                      icon: Icons.remove,
                      onPressed: widget.order.quantity > 0.1
                          ? () => _updateQuantity(
                              widget.order.quantity -
                                  (widget.order.isKiloService ? 0.1 : 1.0),
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                    _QuantityButton(
                      icon: Icons.add,
                      onPressed: () => _updateQuantity(
                        widget.order.quantity +
                            (widget.order.isKiloService ? 0.1 : 1.0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF1FD),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFDCE2FA),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              LanguageService.text(
                                'Total Harga Pembayaran',
                                'Total Payment',
                              ),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${widget.order.quantityLabel} × Rp ${_formatCurrency(widget.order.pricePerUnit)}',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Rp ${_formatCurrency(widget.order.total)}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  key: const Key('store-weighing-info-banner'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFFDE68A),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info,
                        color: Color(0xFFF59E0B),
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              LanguageService.text(
                                'Penimbangan di Toko',
                                'In-Store Weighing',
                              ),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              LanguageService.text(
                                'Satuan berat tidak perlu diisi sekarang.\nTotal biaya dihitung setelah ditimbang petugas.',
                                'Weight does not need to be entered now.\nTotal cost will be calculated after weighing by staff.',
                              ),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                height: 1.45,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _SectionTitle(
                    LanguageService.text(
                      'Jadwal Pengambilan',
                      'Pickup Schedule',
                    ),
                    fontSize: 15,
                  ),
                  Text(
                    LanguageService.text(
                      'Pilih tanggal & slot waktu',
                      'Choose date & time slot',
                    ),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _ScheduleTile(
                icon: Icons.calendar_today_outlined,
                overline: LanguageService.text(
                  'TANGGAL PENGAMBILAN',
                  'PICKUP DATE',
                ),
                label: _dateLabelWithDay(widget.order.pickupDate),
                onTap: _selectDate,
              ),
              const SizedBox(height: 10),
              _ScheduleTile(
                icon: Icons.access_time_rounded,
                overline: LanguageService.text(
                  'JAM PENGAMBILAN',
                  'PICKUP TIME',
                ),
                label: '${widget.order.pickupTime} WIB',
                statusBadge: LanguageService.text('Tersedia', 'Available'),
                onTap: _selectTime,
              ),
            ],
          ),
        );
      },
    );
  }
}

class OrderConfirmationScreen extends StatefulWidget {
  const OrderConfirmationScreen({super.key, required this.order});

  final LaundryOrderDraft order;

  @override
  State<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen> {
  bool _submitting = false;

  Future<void> _placeStoreWeighingOrder() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    try {
      if (widget.order.orderCode == null) {
        if (!await ApiService.instance.hasSession) {
          throw ApiException(
            LanguageService.text(
              'Silakan masuk terlebih dahulu untuk membuat pesanan.',
              'Please sign in first to place an order.',
            ),
          );
        }

        final date = widget.order.pickupDate;
        final pickupDate =
            '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}';

        final userAddress =
            '${AuthService.instance.currentUser?['address'] ?? ''}'.trim();
        final promoCode = await ApiService.instance.appliedPromoCode;
        final created = await ApiService.instance.createOrder({
          if (widget.order.serviceId != null) 'service_id': widget.order.serviceId,
          'service_name': widget.order.service,
          'delivery': widget.order.delivery,
          if (userAddress.isNotEmpty) 'delivery_address': userAddress,
          'category_type':
              widget.order.delivery ? 'delivery' : 'pickup_outlet',
          'weighing_method': widget.order.weighingMethodCode,
          'quantity': 0,
          'pickup_date': pickupDate,
          'pickup_time': widget.order.pickupTime,
          'payment_method': widget.order.paymentMethod.toUpperCase(),
          if (promoCode != null && promoCode.isNotEmpty) 'promo_code': promoCode,
        });

        final code = created['order_code'] as String?;
        if (code == null || code.isEmpty) {
          throw ApiException(
            LanguageService.text(
              'Pesanan gagal dibuat oleh backend.',
              'Failed to create order on backend.',
            ),
          );
        }
        widget.order.orderCode = code;
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => StoreWeighingSuccessScreen(order: widget.order),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${LanguageService.text('Gagal membuat pesanan', 'Failed to place order')}: $error',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final awaitingWeight =
        order.isStoreWeighing && (order.orderCode == null || order.quantity <= 0);

    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final deliveryText = order.delivery
            ? 'Delivery'
            : LanguageService.text('Ambil Sendiri', 'Self Pickup');

        return _OrderStepScaffold(
          title: LanguageService.text(
            'Konfirmasi Pesanan',
            'Order Confirmation',
          ),
          subtitle: LanguageService.text(
            'Langkah 4 dari 4 • Konfirmasi',
            'Step 4 of 4 • Confirmation',
          ),
          currentStep: 4,
          helpMessage: LanguageService.text(
            'Periksa ringkasan layanan, berat cucian, estimasi selesai, lalu lanjutkan ke pembayaran.',
            'Review service summary, laundry weight, estimated completion, and proceed to payment.',
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LanguageService.text(
                            'Total Pembayaran',
                            'Total Payment',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Text(
                          awaitingWeight
                              ? LanguageService.text(
                                  'Setelah ditimbang',
                                  'After weighing',
                                )
                              : 'Rp ${_formatCurrency(order.total)}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: awaitingWeight
                          ? null
                          : () {
                              const methods = [
                                'QRIS',
                                'GOPAY',
                                'DANA',
                                'SHOPEEPAY',
                                'OVO',
                              ];
                              final nextIdx =
                                  (methods.indexOf(order.paymentMethod) + 1) %
                                      methods.length;
                              setState(() {
                                order.paymentMethod = methods[nextIdx];
                              });
                            },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFC7D2FE)),
                        ),
                        child: Text(
                          awaitingWeight
                              ? LanguageService.text(
                                  'Menunggu Penimbangan',
                                  'Awaiting Weighing',
                                )
                              : (order.paymentMethod == 'QRIS'
                                  ? 'QRIS Instant'
                                  : order.paymentMethod),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _ContinueButton(
                label: awaitingWeight
                    ? (_submitting
                        ? LanguageService.text('Memproses...', 'Processing...')
                        : LanguageService.text('Buat Pesanan', 'Place Order'))
                    : LanguageService.text('Bayar Sekarang', 'Pay Now'),
                pill: true,
                leadingIcon: awaitingWeight
                    ? Icons.check_circle_outline_rounded
                    : Icons.lock_outline_rounded,
                onPressed: awaitingWeight
                    ? (_submitting ? null : _placeStoreWeighingOrder)
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => OrderPaymentScreen(order: order),
                          ),
                        );
                      },
              ),
            ],
          ),
          child: Column(
            children: [
              // Card 1: Ringkasan Pesanan
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.text(
                            'Ringkasan Pesanan',
                            'Order Summary',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            order.orderCode != null
                                ? 'ID #${order.orderCode}'
                                : 'ID #SCA-2026',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Inner service summary box
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                              child: WashingMachineIcon(
                                size: 22,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.serviceDisplayName,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                Text(
                                  'Rp ${_formatCurrency(order.pricePerUnit)} / ${order.unit} • $deliveryText',
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              LanguageService.text('Ubah', 'Edit'),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Metode Penimbangan
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.text(
                            'Metode Penimbangan',
                            'Weighing Method',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            setState(() {
                              order.weighingMethod =
                                  order.weighingMethod == WeighingMethod.self
                                      ? WeighingMethod.store
                                      : WeighingMethod.self;
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  order.weighingMethodLabel,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.unfold_more_rounded,
                                  size: 14,
                                  color: AppColors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(height: 1, color: Color(0xFFF1F5F9)),
                    ),

                    // Berat Total / Jumlah Item
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.quantitySummaryLabel,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                            if (!awaitingWeight)
                              Text(
                                LanguageService.text(
                                  'Sesuaikan estimasi',
                                  'Adjust estimate',
                                ),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 9.5,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                          ],
                        ),
                        if (awaitingWeight)
                          Text(
                            LanguageService.text(
                              'Dihitung petugas',
                              'Calculated by staff',
                            ),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () {
                                    if (order.quantity > 1) {
                                      setState(() {
                                        order.quantity = double.parse(
                                          (order.quantity - 1)
                                              .clamp(1.0, 99.0)
                                              .toStringAsFixed(1),
                                        );
                                      });
                                    }
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      '−',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Text(
                                    order.quantityLabel,
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      order.quantity = double.parse(
                                        (order.quantity + 1)
                                            .clamp(1.0, 99.0)
                                            .toStringAsFixed(1),
                                      );
                                    });
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      '+',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(height: 1, color: Color(0xFFF1F5F9)),
                    ),

                    // Harga Layanan
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.text(
                            'Harga Layanan',
                            'Service Price',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Text(
                          awaitingWeight
                              ? LanguageService.text(
                                  'Setelah ditimbang',
                                  'After weighing',
                                )
                              : 'Rp ${_formatCurrency(order.total)}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Ongkir
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.text('Ongkir', 'Shipping'),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_rounded,
                                size: 12,
                                color: Color(0xFF15803D),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                LanguageService.text('Gratis', 'Free'),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Total Box
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            LanguageService.text(
                              'Total Pembayaran',
                              'Total Payment',
                            ),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          Text(
                            awaitingWeight
                                ? LanguageService.text(
                                    'Setelah ditimbang',
                                    'After weighing',
                                  )
                                : 'Rp ${_formatCurrency(order.total)}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Card 2: Estimasi Selesai
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.text(
                            'Estimasi Selesai',
                            'Estimated Completion',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          LanguageService.text('Tepat Waktu', 'On Time'),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.calendar_today_outlined,
                              size: 19,
                              color: Color(0xFFD97706),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _dateLabel(order.pickupDate),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${order.pickupTime} WIB',
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Layar Rincian Harga Hasil Timbangan Toko sebelum masuk ke pembayaran Midtrans.
class StoreWeighingInvoiceScreen extends StatefulWidget {
  const StoreWeighingInvoiceScreen({
    super.key,
    required this.orderCode,
    this.initialOrder,
  });

  final String orderCode;
  final OrderModel? initialOrder;

  @override
  State<StoreWeighingInvoiceScreen> createState() =>
      _StoreWeighingInvoiceScreenState();
}

class _StoreWeighingInvoiceScreenState
    extends State<StoreWeighingInvoiceScreen> {
  OrderModel? _order;
  bool _loading = true;
  String? _error;
  String _selectedMethod = 'QRIS';

  static const _methods = ['QRIS', 'GOPAY', 'DANA', 'SHOPEEPAY', 'OVO'];

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    if (_order != null && _methods.contains(_order!.paymentMethod.toUpperCase())) {
      _selectedMethod = _order!.paymentMethod.toUpperCase();
    }
    _refreshOrder();
  }

  Future<void> _refreshOrder() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await ApiService.instance.fetchOrder(widget.orderCode);
      if (!mounted) return;
      final fetched = OrderModel.fromJson(raw);
      setState(() {
        _order = fetched;
        if (_methods.contains(fetched.paymentMethod.toUpperCase())) {
          _selectedMethod = fetched.paymentMethod.toUpperCase();
        }
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_order == null) _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_order == null) _error = e.toString();
      });
    }
  }

  void _proceedToPayment() {
    final ord = _order;
    if (ord == null || ord.totalAmount <= 0) return;

    final draft = LaundryOrderDraft()
      ..orderCode = ord.orderCode
      ..service = ord.serviceName
      ..unitOverride = ord.unit
      ..priceOverride = ord.pricePerUnit > 0 ? ord.pricePerUnit : null
      ..quantity = ord.quantity
      ..discountAmount = ord.discountAmount
      ..promoCode = ord.promoCode
      ..delivery = ord.delivery
      ..weighingMethod = ord.weighingMethod == 'store'
          ? WeighingMethod.store
          : WeighingMethod.self
      ..paymentMethod = _selectedMethod;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OrderPaymentScreen(order: draft)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ord = _order;
    final qtyText = ord == null
        ? '-'
        : '${ord.quantity % 1 == 0 ? ord.quantity.toInt() : ord.quantity.toStringAsFixed(1)} ${ord.unit}';

    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        return _OrderPage(
          title: LanguageService.text('Detail Tagihan', 'Invoice Details'),
          bottom: _ContinueButton(
            label: LanguageService.text(
              'Lanjut ke Pembayaran',
              'Proceed to Payment',
            ),
            onPressed: (ord != null && ord.totalAmount > 0 && !_loading)
                ? _proceedToPayment
                : null,
          ),
          child: _loading && ord == null
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              : _error != null && ord == null
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        children: [
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _refreshOrder,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            child: Text(LanguageService.text('Coba Lagi', 'Retry')),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: _cardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    LanguageService.text(
                                      'Rincian Hasil Timbangan',
                                      'Weighing Breakdown',
                                    ),
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  if (_loading)
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              _SummaryRow(
                                LanguageService.text('Kode Pesanan', 'Order Code'),
                                '#${ord!.orderCode}',
                              ),
                              _SummaryRow(
                                LanguageService.text('Layanan', 'Service'),
                                ord.serviceName,
                              ),
                              _SummaryRow(
                                LanguageService.text('Metode Timbang', 'Weighing'),
                                ord.weighingMethod == 'store'
                                    ? LanguageService.text('Timbang di Toko', 'Weigh at Store')
                                    : LanguageService.text('Timbang Sendiri', 'Self Weigh'),
                              ),
                              _SummaryRow(
                                LanguageService.text('Berat / Jumlah Aktual', 'Actual Weight / Qty'),
                                qtyText,
                              ),
                              _SummaryRow(
                                LanguageService.text('Tarif Satuan', 'Unit Price'),
                                'Rp ${_formatCurrency(ord.pricePerUnit)}/${ord.unit}',
                              ),
                              _SummaryRow(
                                'Subtotal ($qtyText)',
                                'Rp ${_formatCurrency(ord.subtotal > 0 ? ord.subtotal : ord.totalAmount)}',
                              ),
                              if (ord.discountAmount > 0)
                                _SummaryRow(
                                  '${LanguageService.text('Diskon Promo', 'Promo Discount')}${ord.promoCode != null ? ' (${ord.promoCode})' : ''}',
                                  '- Rp ${_formatCurrency(ord.discountAmount)}',
                                ),
                              _SummaryRow(
                                LanguageService.text('Ongkir', 'Shipping'),
                                'Free',
                              ),
                              const SizedBox(height: 14),
                              _outlinedSummaryRow(
                                LanguageService.text('Total Pembayaran', 'Total Payment'),
                                'Rp ${_formatCurrency(ord.totalAmount)}',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: _cardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                LanguageService.text(
                                  'Pilih Metode Pembayaran',
                                  'Select Payment Method',
                                ),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _methods.map((m) {
                                  final selected = _selectedMethod == m;
                                  return ChoiceChip(
                                    label: Text(
                                      m,
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: selected ? Colors.white : AppColors.primary,
                                      ),
                                    ),
                                    selected: selected,
                                    selectedColor: AppColors.primary,
                                    backgroundColor: Colors.white,
                                    side: const BorderSide(color: AppColors.primary),
                                    onSelected: (_) => setState(() => _selectedMethod = m),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
        );
      },
    );
  }
}

class OrderPaymentScreen extends StatefulWidget {
  const OrderPaymentScreen({super.key, required this.order});

  final LaundryOrderDraft order;

  @override
  State<OrderPaymentScreen> createState() => _OrderPaymentScreenState();
}

class _OrderPaymentScreenState extends State<OrderPaymentScreen> {
  bool _processing = false;
  bool _checking = false;
  bool _navigatedToSuccess = false;
  String? _paymentUrl;
  String? _customStatusMessage;

  String get _statusMessage =>
      _customStatusMessage ??
      LanguageService.text(
        'Klik tombol di atas untuk melanjutkan ke\nhalaman pembayaran.',
        'Tap the button above to continue to\nthe payment page.',
      );

  String get _paymentMethod => widget.order.paymentMethod.toUpperCase();

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _goToSuccess() {
    if (!mounted || _navigatedToSuccess) return;
    _navigatedToSuccess = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PaymentSuccessScreen(order: widget.order),
      ),
    );
  }

  Future<String> _ensureOrder() async {
    if (widget.order.orderCode != null) return widget.order.orderCode!;

    if (!await ApiService.instance.hasSession) {
      throw ApiException(
        LanguageService.text(
          'Silakan masuk terlebih dahulu untuk melakukan pembayaran.',
          'Please sign in first to make a payment.',
        ),
      );
    }

    final date = widget.order.pickupDate;
    final pickupDate =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    final userAddress =
        '${AuthService.instance.currentUser?['address'] ?? ''}'.trim();
    final promoCode = await ApiService.instance.appliedPromoCode;
    final created = await ApiService.instance.createOrder({
      if (widget.order.serviceId != null) 'service_id': widget.order.serviceId,
      'service_name': widget.order.service,
      'delivery': widget.order.delivery,
      if (userAddress.isNotEmpty) 'delivery_address': userAddress,
      'category_type': widget.order.delivery ? 'delivery' : 'pickup_outlet',
      'weighing_method': widget.order.weighingMethodCode,
      'quantity': widget.order.isStoreWeighing ? 0 : widget.order.quantity,
      'pickup_date': pickupDate,
      'pickup_time': widget.order.pickupTime,
      'payment_method': _paymentMethod,
      if (promoCode != null && promoCode.isNotEmpty) 'promo_code': promoCode,
    });

    final code = created['order_code'] as String?;
    if (code == null || code.isEmpty) {
      throw ApiException(
        LanguageService.text(
          'Pesanan gagal dibuat oleh backend.',
          'Failed to create order on backend.',
        ),
      );
    }
    widget.order.orderCode = code;
    return code;
  }

  Future<void> _continue() async {
    if (_processing) return;
    setState(() {
      _processing = true;
      _customStatusMessage = LanguageService.text(
        'Membuat pesanan dan tagihan pembayaran...',
        'Creating order and payment invoice...',
      );
    });

    try {
      final orderCode = await _ensureOrder();
      final payment = await ApiService.instance.createPayment(
        orderCode,
        _paymentMethod,
      );

      final url = (payment['payment_url'] ?? payment['redirect_url']) as String?;
      final paymentStatus = payment['payment_status'] as String?;

      if (paymentStatus == 'paid') {
        _goToSuccess();
        return;
      }
      if (url == null || url.isEmpty) {
        throw ApiException(
          LanguageService.text(
            'Backend tidak mengembalikan URL pembayaran Midtrans. Periksa konfigurasi MIDTRANS_SERVER_KEY.',
            'Backend did not return a Midtrans payment URL. Check MIDTRANS_SERVER_KEY configuration.',
          ),
        );
      }

      _paymentUrl = url;
      if (!mounted) return;
      setState(
        () => _customStatusMessage = LanguageService.text(
          'Menyelesaikan pembayaran...',
          'Completing payment...',
        ),
      );

      if (kIsWeb) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        await _checkStatus(autoAdvance: true);
      } else {
        final completed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => MidtransWebViewScreen(url: url),
          ),
        );
        if (completed == true) {
          await _checkStatus(autoAdvance: true);
        } else if (mounted) {
          setState(
            () => _customStatusMessage = LanguageService.text(
              'Pembayaran belum dikonfirmasi. Tekan "Refresh status pembayaran" untuk mengecek.',
              'Payment not yet confirmed. Tap "Refresh payment status" to check.',
            ),
          );
        }
      }
    } on ApiException catch (error) {
      _showError(error.message);
      if (mounted) setState(() => _customStatusMessage = error.message);
    } catch (error) {
      _showError(
        '${LanguageService.text('Gagal memproses pembayaran', 'Failed to process payment')}: $error',
      );
      if (mounted) {
        setState(
          () => _customStatusMessage = LanguageService.text(
            'Gagal memproses pembayaran.',
            'Failed to process payment.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  bool _isPaid(Map<String, dynamic> data) {
    if (data['payment_status'] == 'paid') return true;
    final payment = data['payment'];
    return payment is Map && payment['status'] == 'paid';
  }

  Future<void> _checkStatus({bool autoAdvance = false}) async {
    final orderCode = widget.order.orderCode;
    if (orderCode == null) {
      _showError(
        LanguageService.text(
          'Belum ada tagihan pembayaran.',
          'No payment invoice yet.',
        ),
      );
      return;
    }
    if (_checking) return;
    setState(() {
      _checking = true;
      _customStatusMessage = LanguageService.text(
        'Mengecek status pembayaran...',
        'Checking payment status...',
      );
    });

    try {
      final attempts = autoAdvance ? 10 : 1;
      for (var i = 0; i < attempts; i++) {
        final data = await ApiService.instance.fetchPaymentStatus(orderCode);
        if (_isPaid(data)) {
          if (mounted) {
            setState(
              () => _customStatusMessage = LanguageService.text(
                'Pembayaran berhasil.',
                'Payment successful.',
              ),
            );
          }
          _goToSuccess();
          return;
        }
        if (i < attempts - 1) {
          await Future<void>.delayed(const Duration(seconds: 2));
        }
      }
      if (mounted) {
        setState(
          () => _customStatusMessage = LanguageService.text(
            'Pembayaran masih tertunda. Selesaikan pembayaran di halaman Midtrans, lalu cek lagi.',
            'Payment is still pending. Complete payment on the Midtrans page, then check again.',
          ),
        );
      }
      _showError(
        LanguageService.text(
          'Status pembayaran belum lunas.',
          'Payment is not settled yet.',
        ),
      );
    } on ApiException catch (error) {
      _showError(error.message);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _openPaymentPage() async {
    final url = _paymentUrl;
    if (url == null || url.isEmpty) {
      await _continue();
      return;
    }
    if (kIsWeb) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      await _checkStatus(autoAdvance: true);
      return;
    }
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => MidtransWebViewScreen(url: url)),
    );
    if (completed == true) await _checkStatus(autoAdvance: true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        const cardColor = Color(0xFFF0F5FD);

        return _OrderPage(
          title: LanguageService.text('PEMBAYARAN', 'PAYMENT'),
          bottom: _ContinueButton(
            label: _processing
                ? LanguageService.text('Memproses...', 'Processing...')
                : LanguageService.text('Bayar Sekarang', 'Pay Now'),
            onPressed: _processing ? null : _continue,
          ),
          child: Column(
            children: [
              if (widget.order.total > 0) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFDCE3F1)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.order.orderCode != null
                                ? '#${widget.order.orderCode} • $_paymentMethod'
                                : '${widget.order.service} • $_paymentMethod',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                          Text(
                            '${widget.order.quantityLabel} × Rp ${_formatCurrency(widget.order.pricePerUnit)}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Rp ${_formatCurrency(widget.order.total)}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              ElevatedButton(
                onPressed: _checking ? null : () => _checkStatus(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 11,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  _checking
                      ? LanguageService.text('Mengecek...', 'Checking...')
                      : LanguageService.text(
                          'Refresh status pembayaran',
                          'Refresh payment status',
                        ),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 36),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 36, 22, 28),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _OfficialPaymentIllustration(
                      backgroundColor: cardColor,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      LanguageService.text(
                        'Selesaikan Pembayaran\ndi Halaman Resmi',
                        'Complete Payment\non Official Page',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        color: Color(0xFF121C33),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: _processing ? null : _openPaymentPage,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF121C33),
                          backgroundColor: Colors.white.withValues(alpha: 0.4),
                          side: const BorderSide(
                            color: Color(0xFFBAC4D6),
                            width: 1.1,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.open_in_new_rounded,
                              size: 19,
                              color: Color(0xFF121C33),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              LanguageService.text(
                                'Buka Halaman Pembayaran',
                                'Open Payment Page',
                              ),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF121C33),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _statusMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        height: 1.45,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          LanguageService.text(
                            'Pembayaran Aman & Terenkripsi',
                            'Secure & Encrypted Payment',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OfficialPaymentIllustration extends StatelessWidget {
  const _OfficialPaymentIllustration({required this.backgroundColor});

  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 92,
      child: CustomPaint(
        painter: _OfficialPaymentPainter(backgroundColor: backgroundColor),
      ),
    );
  }
}

class _OfficialPaymentPainter extends CustomPainter {
  const _OfficialPaymentPainter({required this.backgroundColor});

  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeColor = Color(0xFF152242);
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillDotPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.fill;

    // Outer browser window
    final browserRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, 4, size.width - 18, size.height - 16),
      const Radius.circular(6),
    );
    canvas.drawRRect(browserRect, strokePaint);

    // Top browser bar divider
    final barY = 17.0;
    canvas.drawLine(
      Offset(4, barY),
      Offset(4 + size.width - 18, barY),
      strokePaint,
    );

    // Three window dots
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(12.5 + i * 6.5, 10.5),
        1.5,
        fillDotPaint,
      );
    }

    // Shield inside the browser window
    final cx = 4 + (size.width - 18) / 2;
    const shieldTop = 27.0;
    const shieldW = 30.0;
    const shieldH = 34.0;
    final shieldPath = Path()
      ..moveTo(cx, shieldTop)
      ..lineTo(cx + shieldW / 2, shieldTop + 5)
      ..lineTo(cx + shieldW / 2, shieldTop + shieldH * 0.48)
      ..quadraticBezierTo(
        cx + shieldW / 2,
        shieldTop + shieldH * 0.82,
        cx,
        shieldTop + shieldH,
      )
      ..quadraticBezierTo(
        cx - shieldW / 2,
        shieldTop + shieldH * 0.82,
        cx - shieldW / 2,
        shieldTop + shieldH * 0.48,
      )
      ..lineTo(cx - shieldW / 2, shieldTop + 5)
      ..close();
    canvas.drawPath(shieldPath, strokePaint);

    // Overlapping external-link badge on bottom-right corner
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - 36, size.height - 36, 32, 32),
      const Radius.circular(6),
    );
    final maskPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawRRect(badgeRect.inflate(3), maskPaint);
    canvas.drawRRect(badgeRect, strokePaint);

    // Diagonal arrow inside external-link badge
    final arrowLeft = size.width - 25;
    final arrowBottom = size.height - 15;
    final arrowRight = size.width - 13;
    final arrowTop = size.height - 27;
    canvas.drawLine(
      Offset(arrowLeft, arrowBottom),
      Offset(arrowRight, arrowTop),
      strokePaint,
    );
    final arrowHead = Path()
      ..moveTo(arrowRight - 9, arrowTop)
      ..lineTo(arrowRight, arrowTop)
      ..lineTo(arrowRight, arrowTop + 9);
    canvas.drawPath(arrowHead, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _OfficialPaymentPainter oldDelegate) =>
      oldDelegate.backgroundColor != backgroundColor;
}

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key, required this.order});

  final LaundryOrderDraft order;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        return _OrderPage(
          title: LanguageService.text('PEMBAYARAN', 'PAYMENT'),
          bottom: _ContinueButton(
            label: LanguageService.text('Check Pesanan', 'Check Order'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PaidOrderSummaryScreen(order: order),
                ),
              );
            },
          ),
          child: Center(
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 245),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
              decoration: _cardDecoration(),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 78,
                    color: Color(0xFF00C853),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    LanguageService.text(
                      'Pembayaran berhasil\ndan selesai. Terimakasih',
                      'Payment successful\nand completed. Thank you',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class StoreWeighingSuccessScreen extends StatelessWidget {
  const StoreWeighingSuccessScreen({super.key, required this.order});

  final LaundryOrderDraft order;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        return _OrderPage(
          title: LanguageService.text('PESANAN DIBUAT', 'ORDER PLACED'),
          bottom: _ContinueButton(
            label: LanguageService.text('Check Pesanan', 'Check Order'),
            pill: true,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PaidOrderSummaryScreen(order: order),
                ),
              );
            },
          ),
          child: Center(
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 260),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
              decoration: _cardDecoration(),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 78,
                    color: Color(0xFF00C853),
                  ),
                  const SizedBox(height: 24),
                  if (order.orderCode != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF1FD),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        order.orderCode!,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    LanguageService.text(
                      'Pesanan berhasil dibuat!\nMenunggu penimbangan petugas.',
                      'Order placed successfully!\nAwaiting staff weighing.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 17,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    LanguageService.text(
                      'Total biaya akan dihitung setelah cucian ditimbang di toko.',
                      'Total cost will be calculated after your laundry is weighed at the store.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      height: 1.45,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class PaidOrderSummaryScreen extends StatelessWidget {
  const PaidOrderSummaryScreen({super.key, required this.order});

  final LaundryOrderDraft order;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        return _OrderPage(
          title: LanguageService.text('Detail Pesanan', 'Order Details'),
          bottom: _ContinueButton(
            label: LanguageService.text('Beranda', 'Home'),
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const DashboardScreen()),
                (route) => false,
              );
            },
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: _cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LanguageService.text('Ringkasan Pesanan', 'Order Summary'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  order.serviceDisplayName,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                if (order.orderCode != null)
                  _SummaryRow(
                    LanguageService.text('Kode Pesanan', 'Order Code'),
                    order.orderCode!,
                  ),
                _SummaryRow(
                  LanguageService.text(
                    'Metode Penimbangan',
                    'Weighing Method',
                  ),
                  order.weighingMethodLabel,
                ),
                _SummaryRow(
                  order.quantitySummaryLabel,
                  order.isStoreWeighing
                      ? LanguageService.text(
                          'Dihitung petugas',
                          'Calculated by staff',
                        )
                      : order.quantityLabel,
                ),
                _SummaryRow(
                  LanguageService.text('Total harga', 'Total price'),
                  order.isStoreWeighing
                      ? LanguageService.text(
                          'Setelah ditimbang',
                          'After weighing',
                        )
                      : 'Rp ${_formatCurrency(order.total)}',
                ),
                _SummaryRow(
                  LanguageService.text('Ongkir', 'Shipping'),
                  'Free',
                ),
                const SizedBox(height: 14),
                Text(
                  LanguageService.text('Estimasi', 'Estimated'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                _SummaryRow(
                  _dateLabel(order.pickupDate),
                  '${order.pickupTime} WIB',
                ),
                const SizedBox(height: 18),
                _outlinedSummaryRow(
                  order.isStoreWeighing
                      ? LanguageService.text(
                          'Menunggu Penimbangan Petugas',
                          'Awaiting Staff Weighing',
                        )
                      : LanguageService.text('Sedang di proses', 'In progress'),
                  '',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OrderPage extends StatelessWidget {
  const _OrderPage({
    required this.title,
    required this.child,
    required this.bottom,
  });

  final String title;
  final Widget child;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 18),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    customBorder: const CircleBorder(),
                    child: const CircleAvatar(
                      radius: 19,
                      backgroundColor: AppColors.primary,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                          letterSpacing: 0.6,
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
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: child,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 12, 26, 28),
              child: bottom,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.fontSize = 17});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: AppColors.textDark,
      ),
    );
  }
}

class _WeighingMethodCard extends StatelessWidget {
  const _WeighingMethodCard({
    super.key,
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: selected ? AppColors.primary : AppColors.textMuted,
                  ),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : const Color(0xFF94A3B8),
                        width: 1.6,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: selected
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary,
                            ),
                          )
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.primary : AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderStepScaffold extends StatelessWidget {
  const _OrderStepScaffold({
    required this.title,
    required this.subtitle,
    required this.currentStep,
    required this.helpMessage,
    required this.child,
    required this.bottom,
  });

  final String title;
  final String subtitle;
  final int currentStep;
  final String helpMessage;
  final Widget child;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textDark,
                            size: 19,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          showDialog<void>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              title: Text(
                                title,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              content: Text(
                                helpMessage,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(
                                    LanguageService.text('Mengerti', 'Got it'),
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: const Icon(
                            Icons.help_outline_rounded,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(4, (index) {
                      final active = index < currentStep;
                      return Expanded(
                        child: Container(
                          height: 3.5,
                          margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primary
                                : const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: child,
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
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
              child: bottom,
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : const Color(0xFF475569),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryMethodCard extends StatelessWidget {
  const _CategoryMethodCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.badgeText,
    required this.badgeBg,
    required this.badgeColor,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String badgeText;
  final Color badgeBg;
  final Color badgeColor;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: selected ? 0.05 : 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: selected ? Colors.white : AppColors.textDark,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badgeText,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: AppColors.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.primary : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? AppColors.primary
                        : const Color(0xFFCBD5E1),
                    width: 1.6,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({
    required this.label,
    required this.onPressed,
    this.pill = false,
    this.showArrow = false,
    this.leadingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool pill;
  final bool showArrow;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: pill ? 48 : 54,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: pill ? 0 : 2,
          shape: pill
              ? const StadiumBorder()
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 18),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: pill ? 14.5 : 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
            if (showArrow) ...[
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}


class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: Material(
        color: const Color(0xFFF3F5FE),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFD8DFFC), width: 1),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 18,
              color: onPressed == null
                  ? AppColors.textHint
                  : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({
    required this.icon,
    required this.overline,
    required this.label,
    required this.onTap,
    this.statusBadge,
  });

  final IconData icon;
  final String overline;
  final String label;
  final VoidCallback onTap;
  final String? statusBadge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF1FD),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      overline,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              if (statusBadge != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusBadge!,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                color: AppColors.primary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _outlinedSummaryRow(String label, String value) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.primary),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    ),
  );
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: const Color(0xFFFAFAFA),
    borderRadius: BorderRadius.circular(17),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.12),
        blurRadius: 4,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

String _dateLabel(DateTime date) {
  const monthsId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  const monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final months = LanguageService.instance.isEnglish ? monthsEn : monthsId;
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _dateLabelWithDay(DateTime date) {
  const daysId = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  const daysEn = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  final days = LanguageService.instance.isEnglish ? daysEn : daysId;
  return '${days[date.weekday - 1]}, ${_dateLabel(date)}';
}

String _formatCurrency(int amount) {
  final digits = amount.toString();
  final result = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      result.write('.');
    }
    result.write(digits[index]);
  }
  return result.toString();
}
