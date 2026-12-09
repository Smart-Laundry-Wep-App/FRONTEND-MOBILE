import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sca_smart_laundry/main.dart';
import 'package:sca_smart_laundry/screens/dashboard_screen.dart';
import 'package:sca_smart_laundry/screens/gps_tracking_screen.dart';
import 'package:sca_smart_laundry/screens/login_screen.dart';
import 'package:sca_smart_laundry/screens/order_flow_screens.dart';
import 'package:sca_smart_laundry/screens/profile_screen.dart';
import 'package:sca_smart_laundry/screens/welcome_screen.dart';
import 'package:sca_smart_laundry/services/auth_service.dart';
import 'package:sca_smart_laundry/widgets/app_bottom_nav_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('App renders WelcomeScreen and handles Masuk / Guest order flow', (
    WidgetTester tester,
  ) async {
    await AuthService.instance.logout();
    await tester.pumpWidget(const SCASmartLaundryApp());

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('SCA Smart Laundry'), findsWidgets);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Masuk Tanpa Daftar'), findsOneWidget);

    // 1. Tap "Masuk" -> opens LoginScreen
    await tester.tap(find.byKey(const Key('welcome-login-button')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('CUCI BERSIH, CEPAT & TEPAT WAKTU'), findsWidgets);

    // Back to WelcomeScreen, then tap "Masuk Tanpa Daftar" -> DashboardScreen
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tap(find.byKey(const Key('welcome-guest-button')));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.text('Tamu'), findsOneWidget);

    // Guest trying to place an order -> redirected to LoginScreen
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('WelcomeScreen parallax PageView transitions smoothly across all 3 slides', (
    WidgetTester tester,
  ) async {
    await AuthService.instance.logout();
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      find.text('Pengalaman Laundry yang Menyenangkan Bersama SCA!'),
      findsOneWidget,
    );

    // Swipe to Slide 2
    await tester.drag(find.byType(PageView), const Offset(-450, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text('Antar-Jemput Kurir & Lacak Lokasi Real-Time'),
      findsOneWidget,
    );

    // Swipe to Slide 3
    await tester.drag(find.byType(PageView), const Offset(-450, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text('Penimbangan Fleksibel & Pembayaran Praktis'),
      findsOneWidget,
    );
  });

  testWidgets('Order flow selects a service before its category', (
    WidgetTester tester,
  ) async {
    await AuthService.instance.saveSession('test-jwt-token', {
      'name': 'Rendra Tester',
      'phone': '081234567890',
      'address': 'Jl. Soekarno Hatta No. 1, Malang',
    });
    addTearDown(() async => AuthService.instance.logout());

    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('Pesan Laundry'), findsOneWidget);
    await tester.tap(find.text('Mulai Pesan'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Layanan'), findsOneWidget);
    await tester.ensureVisible(find.text('Cuci Selimut'));
    await tester.tap(find.text('Cuci Selimut'));
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Kategori'), findsOneWidget);
    expect(find.text('Cuci Selimut'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Pesanan'), findsOneWidget);
    expect(find.text('Cuci Selimut'), findsOneWidget);
    expect(find.text('Rp 25.000/pcs'), findsOneWidget);
    expect(find.text('Jumlah Item'), findsOneWidget);
    expect(find.text('1 pcs × Rp 25.000'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Jumlah Item'), findsOneWidget);
    expect(find.text('1 pcs'), findsOneWidget);
  });

  testWidgets('Cuci Kering uses kilogram units and supports weighing methods', (
    WidgetTester tester,
  ) async {
    final order = LaundryOrderDraft();
    await tester.pumpWidget(
      MaterialApp(home: OrderDetailsScreen(order: order)),
    );

    expect(find.text('Rp 10.000/kg'), findsOneWidget);
    expect(find.text('Cuci Kering - Reguler'), findsOneWidget);
    expect(find.text('Metode Penimbangan'), findsOneWidget);
    expect(find.text('Timbang Sendiri'), findsOneWidget);
    expect(find.text('Timbang di Toko'), findsOneWidget);
    expect(find.text('Jumlah Berat'), findsOneWidget);
    expect(find.text('1 kg × Rp 10.000'), findsOneWidget);
    expect(find.text('Tersedia'), findsOneWidget);

    await tester.tap(find.byKey(const Key('weighing-method-store')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('store-weighing-info-banner')), findsOneWidget);
    expect(find.text('Penimbangan di Toko'), findsOneWidget);
    expect(find.text('Jumlah Berat'), findsNothing);
    expect(find.text('Total Harga Pembayaran'), findsNothing);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Timbang di Toko'), findsOneWidget);
    expect(find.text('Dihitung petugas'), findsOneWidget);
    expect(find.text('Buat Pesanan'), findsOneWidget);
  });

  testWidgets('Cuci Express renders estimation badge and existing price', (
    WidgetTester tester,
  ) async {
    final order = LaundryOrderDraft()
      ..service = 'Cuci Express'
      ..quantity = 2;
    await tester.pumpWidget(
      MaterialApp(home: OrderDetailsScreen(order: order)),
    );

    expect(find.text('Cuci Express'), findsOneWidget);
    expect(find.text('Rp 15.000/kg'), findsOneWidget);
    expect(find.text('Estimasi 6 Jam'), findsOneWidget);
    expect(find.text('2 kg × Rp 15.000'), findsOneWidget);
    expect(find.text('Rp 30.000'), findsOneWidget);
  });

  testWidgets('Tracking map opens fullscreen and returns to tracking', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GpsTrackingScreen()));

    await tester.ensureVisible(
      find.byKey(const Key('tracking-map-fullscreen')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tracking-map-fullscreen')));
    await tester.pumpAndSettle();

    final mapSize = tester.getSize(
      find.byKey(const Key('tracking-map-expanded-view')),
    );
    expect(mapSize.width, lessThan(800));
    expect(mapSize.height, lessThan(600));

    await tester.tap(find.byKey(const Key('tracking-map-fullscreen-exit')));
    await tester.pumpAndSettle();

    expect(find.byType(GpsTrackingScreen), findsOneWidget);
  });

  testWidgets('Profile center button returns to dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));

    await tester.tap(find.byType(HomeBerandaIcon));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('Guest ProfileScreen renders reference layout and toggles language', (
    WidgetTester tester,
  ) async {
    await AuthService.instance.logout();
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(
      find.text('Bergabunglah untuk keuntungan yang\nlebih banyak'),
      findsOneWidget,
    );
    expect(find.text('MASUK'), findsOneWidget);
    expect(find.text('Pusat Bantuan'), findsOneWidget);
    expect(find.text('Tentang SCA Smart Laundry'), findsOneWidget);
    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.text('Versi 1.0.0'), findsOneWidget);
    expect(find.text('Copyright © 2026 SCA Smart Laundry'), findsOneWidget);
    expect(find.text('ID'), findsOneWidget);

    await tester.tap(find.byKey(const Key('guest-profile-lang-switch')));
    await tester.pumpAndSettle();

    expect(find.text('EN'), findsOneWidget);
    expect(find.text('SIGN IN'), findsOneWidget);

    // Restore Indonesian for subsequent tests
    await tester.tap(find.byKey(const Key('guest-profile-lang-switch')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('guest-profile-login-button')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Profile tab opens the account and settings screen', (
    WidgetTester tester,
  ) async {
    await AuthService.instance.saveSession('test-jwt-token', {
      'name': 'Rendra Tester',
      'phone': '081234567890',
      'address': 'Jl. Soekarno Hatta No. 1, Malang',
    });
    addTearDown(() async => AuthService.instance.logout());

    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Profil Pengguna'), findsOneWidget);
    expect(find.text('Edit Profil dan Informasi'), findsOneWidget);
    expect(find.text('Kelola Notifikasi'), findsOneWidget);
    expect(find.byKey(const Key('profile-avatar')), findsOneWidget);

    await tester.tap(find.text('Bahasa'));
    await tester.pumpAndSettle();

    expect(find.text('Pilihan Bahasa'), findsOneWidget);
    expect(find.text('English (US)'), findsOneWidget);
    expect(find.text('Indonesia (INA)'), findsOneWidget);

    await tester.tap(find.text('English (US)'));
    await tester.pumpAndSettle();
    expect(find.text('EN'), findsOneWidget);

    await tester.tap(find.text('Manage Notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('General'), findsOneWidget);
    expect(find.text('System & Service Updates'), findsOneWidget);
    expect(find.text('Others'), findsOneWidget);
    expect(find.text('Payment Requests'), findsOneWidget);

    final firstSwitch = tester.getRect(
      find.byKey(const Key('notification-switch-Pembaruan Aplikasi')),
    );
    final secondSwitch = tester.getRect(
      find.byKey(const Key('notification-switch-Pengingat Tagihan')),
    );
    expect(secondSwitch.top - firstSwitch.bottom, greaterThanOrEqualTo(6));

    await tester.tap(find.byKey(const Key('notification-switch-Suara')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notification-back')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Manage Notifications'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Semantics>(find.byKey(const Key('notification-switch-Suara')))
          .properties
          .toggled,
      isTrue,
    );

    await tester.tap(find.byKey(const Key('notification-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profile & Information'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Province'), findsOneWidget);
    expect(find.text('City / Regency'), findsOneWidget);
    expect(find.text('Full Address'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('profile-name')),
      'Ardhiva Riyo',
    );
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Ardhiva Riyo'), findsOneWidget);
  });
}
