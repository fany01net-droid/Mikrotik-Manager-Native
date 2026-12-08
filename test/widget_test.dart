import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fnet/main.dart';
import 'package:fnet/models/mikrotik_models.dart';
import 'package:fnet/screens/dhcp_screen.dart';
import 'package:fnet/screens/main_navigation_screen.dart';
import 'package:fnet/screens/pppoe_screen.dart';
import 'package:fnet/screens/splash_screen.dart';
import 'package:fnet/widgets/loading_indicator_m3e.dart';
import 'package:fnet/widgets/user_card_m3.dart';

void main() {
  testWidgets('MikrotikManagerApp loads login screen when not logged in', (WidgetTester tester) async {
    await tester.pumpWidget(const MikrotikManagerApp(
      initialLoggedIn: false,
      initialTheme: 'dark',
      showSplash: false,
    ));
    await tester.pumpAndSettle();

    expect(find.text('Mikrotik Manager'), findsWidgets);
    expect(find.text('Masuk untuk mengelola router MikroTik.'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('MikrotikManagerApp loads main navigation and home content when logged in', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MikrotikManagerApp(
      initialLoggedIn: true,
      initialTheme: 'dark',
      showSplash: false,
    ));

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.byTooltip('PPPoE'), findsOneWidget);
    expect(find.byTooltip('Hotspot'), findsOneWidget);
    expect(find.byTooltip('DHCP'), findsOneWidget);
    expect(find.byTooltip('Pengaturan'), findsOneWidget);
    expect(find.text('Memuat data Dashboard...'), findsOneWidget);

    // Let menu entrance animation settle so bottom navigation bar is in position
    await tester.pump(const Duration(milliseconds: 700));

    // Switch to Pengaturan tab
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();

    // Active tab shows label in pill, previously active tab shows tooltip
    expect(find.text('Pengaturan'), findsWidgets);
    expect(find.byTooltip('Dashboard'), findsOneWidget);

    // Verify settings has no 'M. Ihwan', no 'Online' badge, and no 'Tambah Router' / 'Daftar Router' card
    expect(find.text('M. Ihwan'), findsNothing);
    expect(find.text('Online'), findsNothing);
    expect(find.text('Tambah Router'), findsNothing);
    expect(find.text('Daftar Router MikroTik'), findsNothing);

    // Verify active settings items
    expect(find.text('Auto Reconnect'), findsOneWidget);
    expect(find.text('Mode Gelap'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Keluar dari Akun Router'), 100);
    expect(find.text('Keluar dari Akun Router'), findsOneWidget);
  });

  testWidgets('Pengaturan can open Tambah Router modal with Material 3 bottom sheet', (WidgetTester tester) async {
    await tester.pumpWidget(const MikrotikManagerApp(
      initialLoggedIn: true,
      initialTheme: 'dark',
      showSplash: false,
    ));
    await tester.pump(const Duration(milliseconds: 700));

    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();

    // Verify Tambah button exists
    expect(find.text('Tambah'), findsOneWidget);

    // Tap Tambah button to open bottom sheet
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    // Verify bottom sheet content
    expect(find.text('Tambah Profil Router'), findsOneWidget);
    expect(find.text('Nama Router'), findsOneWidget);
    expect(find.text('Host / IP Router'), findsOneWidget);
    expect(find.text('Username RouterOS'), findsOneWidget);
    expect(find.text('Tes Koneksi'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);

    // Tap Tes Koneksi - verify inline error (no SnackBar)
    await tester.tap(find.text('Tes Koneksi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Koneksi gagal'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    // Close bottom sheet
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Profil Router'), findsNothing);
  });

  testWidgets('PPPoE, Hotspot, and DHCP screens hide top buttons/TabBar when loading and when loading fails', (WidgetTester tester) async {
    await tester.pumpWidget(const MikrotikManagerApp(
      initialLoggedIn: true,
      initialTheme: 'dark',
      showSplash: false,
    ));
    await tester.pump(const Duration(milliseconds: 700));

    // Tap PPPoE tab - verify while loading
    await tester.tap(find.byTooltip('PPPoE'));
    await tester.pump(); // frame 1: loading
    expect(find.byType(TabBar), findsNothing);
    expect(find.byType(LoadingIndicatorM3E), findsWidgets);
    expect(find.text('Memuat data PPPoE...'), findsOneWidget);

    // Wait until network timeout/fail
    await tester.pumpAndSettle();
    expect(find.text('Gagal Menghubungi Router'), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    expect(find.byTooltip('Tambah Pelanggan'), findsNothing);

    // Tap Hotspot tab - verify while loading
    await tester.tap(find.byTooltip('Hotspot'));
    await tester.pump(); // frame 1: loading
    expect(find.byType(TabBar), findsNothing);
    expect(find.byType(LoadingIndicatorM3E), findsWidgets);
    expect(find.text('Memuat data Hotspot...'), findsOneWidget);

    // Wait until network timeout/fail
    await tester.pumpAndSettle();
    expect(find.text('Gagal Menghubungi Router'), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    expect(find.byTooltip('Tambah Voucher'), findsNothing);

    // Tap DHCP tab - verify while loading
    await tester.tap(find.byTooltip('DHCP'));
    await tester.pump(); // frame 1: loading
    expect(find.byType(TabBar), findsNothing);
    expect(find.byType(LoadingIndicatorM3E), findsWidgets);
    expect(find.text('Memuat data DHCP Server...'), findsOneWidget);

    // Wait until network timeout/fail
    await tester.pumpAndSettle();
    expect(find.text('Gagal Menghubungi Router'), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
  });

  testWidgets('AppBar has search button on PPPoE, Hotspot, and DHCP, replacing theme toggle', (WidgetTester tester) async {
    await tester.pumpWidget(const MikrotikManagerApp(
      initialLoggedIn: true,
      initialTheme: 'dark',
      showSplash: false,
    ));
    await tester.pump(const Duration(milliseconds: 700));

    // On Dashboard, theme icon is not in AppBar
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
    expect(find.byIcon(Icons.light_mode_outlined), findsNothing);
    expect(find.byTooltip('Cari'), findsNothing);

    // Switch to PPPoE tab
    await tester.tap(find.byTooltip('PPPoE'));
    await tester.pumpAndSettle();

    // Verify search icon exists in AppBar and theme icon does not
    expect(find.byTooltip('Cari'), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);

    // Tap search in AppBar
    await tester.tap(find.byTooltip('Cari'));
    await tester.pumpAndSettle();

    // Verify search input field is visible
    expect(find.byTooltip('Tutup Pencarian'), findsOneWidget);

    // Close search
    await tester.tap(find.byTooltip('Tutup Pencarian'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Cari'), findsOneWidget);
  });

  testWidgets('DHCP screen displays consistent error empty state when loading fails', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: DhcpScreen(
        profile: RouterProfile(id: 'err-test', name: 'Offline Router', host: '127.0.0.1', port: 19999, username: 'admin'),
        onConvertToPppoe: ({required name, required ip, required comment}) {},
      ),
    ));

    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
    expect(find.text('Gagal Menghubungi Router'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets('UserCardM3 supports selection mode and long press', (WidgetTester tester) async {
    bool longPressed = false;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: UserCardM3(
          username: 'test_user',
          profile: 'default',
          sisaHari: 'Aktif',
          isSelected: true,
          isSelectionMode: true,
          onLongPress: () => longPressed = true,
        ),
      ),
    ));

    expect(find.text('test_user'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.longPress(find.text('test_user'));
    expect(longPressed, isTrue);
  });

  testWidgets('SplashScreen renders FNet brand, badge, and finishes on tap', (WidgetTester tester) async {
    bool finished = false;
    await tester.pumpWidget(MaterialApp(
      home: SplashScreen(
        onFinish: () => finished = true,
        themeColor: 'blue',
        isDark: true,
      ),
    ));

    expect(find.text('Fanny Network'), findsOneWidget);
    expect(find.text('MikroTik Network Manager'), findsOneWidget);
    expect(find.text('Internet Cepat, Stabil & Terpercaya'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    // Tap to skip
    await tester.tap(find.byType(SplashScreen));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(finished, isTrue);
  });

  testWidgets('SplashScreen has no rounded stage Card and matches surface background in light and dark modes', (WidgetTester tester) async {
    for (final isDark in [true, false]) {
      await tester.pumpWidget(MaterialApp(
        home: SplashScreen(
          onFinish: () {},
          themeColor: 'blue',
          isDark: isDark,
        ),
      ));

      await tester.pump(const Duration(milliseconds: 2200));

      expect(find.byType(Card), findsNothing);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      final scaffoldCtx = tester.element(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(Theme.of(scaffoldCtx).colorScheme.surface));
    }
  });

  test('AppUser model and multi-user storage with superuser and biasa roles', () async {
    const user = AppUser(
      id: 'test-user-1',
      username: 'operator1',
      password: 'password123',
      role: 'biasa',
    );

    expect(user.isSuperuser, isFalse);
    expect(user.roleDisplay, 'Biasa');

    final json = user.toJson();
    final parsed = AppUser.fromJson(json);
    expect(parsed.id, user.id);
    expect(parsed.username, user.username);
    expect(parsed.role, 'biasa');

    const superUser = AppUser(
      id: 'test-super-1',
      username: 'admin2',
      password: 'secretpassword',
      role: 'superuser',
    );
    expect(superUser.isSuperuser, isTrue);
    expect(superUser.roleDisplay, 'Superuser');
  });

  testWidgets('Pengaturan can open Kelola Pengguna modal with Material 3 bottom sheet', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MikrotikManagerApp(
      initialLoggedIn: true,
      initialTheme: 'dark',
      showSplash: false,
    ));

    await tester.pump(const Duration(milliseconds: 700));

    // Switch to Pengaturan tab
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();

    // Scroll until Kelola Pengguna tile is visible
    await tester.scrollUntilVisible(find.text('Kelola Pengguna & Hak Akses'), 100);
    expect(find.text('Kelola Pengguna & Hak Akses'), findsOneWidget);

    // Tap to open Kelola Pengguna Modal Bottom Sheet
    await tester.tap(find.text('Kelola Pengguna & Hak Akses'));
    await tester.pumpAndSettle();

    // Verify modal bottom sheet content
    expect(find.textContaining('Kelola Pengguna'), findsWidgets);
    expect(find.text('Tambah Pengguna Baru'), findsOneWidget);
    expect(find.text('superadmin'), findsOneWidget);

    // Tap Tambah Pengguna Baru and verify dialog size remains identical across roles
    await tester.tap(find.text('Tambah Pengguna Baru'));
    await tester.pumpAndSettle();

    final sizeBiasa = tester.getSize(find.byType(AlertDialog));
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Superuser'),
      ),
    );
    await tester.pumpAndSettle();
    final sizeSuperuser = tester.getSize(find.byType(AlertDialog));
    expect(sizeSuperuser, equals(sizeBiasa));
  });

  testWidgets('Dashboard 3-dots menu opens Style Widget sheet with Material You Expressive option', (WidgetTester tester) async {
    await tester.pumpWidget(const MikrotikManagerApp(
      initialLoggedIn: true,
      initialTheme: 'dark',
      showSplash: false,
    ));

    await tester.pump(const Duration(milliseconds: 700));

    // Open Dashboard 3-dots menu in AppBar
    await tester.tap(find.byTooltip('Opsi Dashboard').first);
    await tester.pumpAndSettle();

    expect(find.text('Style Widget'), findsOneWidget);

    await tester.tap(find.text('Style Widget'));
    await tester.pumpAndSettle();

    expect(find.text('Style Widget Dashboard'), findsOneWidget);
    expect(find.text('Standar Material 3'), findsOneWidget);
    expect(find.text('Material You Expressive'), findsOneWidget);

    // Select Material You Expressive
    await tester.tap(find.text('Material You Expressive'));
    await tester.pumpAndSettle();

    expect(find.text('Style Widget Dashboard'), findsNothing);
  });

  testWidgets('MainNavigationScreen forwards floating bottom nav bar height into child viewPadding for FAB clearance', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MikrotikManagerApp(
      initialLoggedIn: true,
      initialTheme: 'dark',
      showSplash: false,
    ));

    await tester.pump(const Duration(milliseconds: 700));

    // Switch to PPPoE tab (which hosts a nested Scaffold with FloatingActionButton)
    await tester.tap(find.byTooltip('PPPoE'));
    await tester.pumpAndSettle();

    final pppoeContext = tester.element(find.byType(PppoeScreen));
    final navBarCard = find.ancestor(
      of: find.byTooltip('Hotspot'),
      matching: find.byType(Card),
    );
    final navBarTop = tester.getTopLeft(navBarCard).dy;
    final screenHeight = tester.getSize(find.byType(MainNavigationScreen)).height;
    final navBarOccupiedHeight = screenHeight - navBarTop;

    final mq = MediaQuery.of(pppoeContext);
    expect(mq.padding.bottom, greaterThanOrEqualTo(navBarOccupiedHeight - 1.0));
    expect(mq.viewPadding.bottom, greaterThanOrEqualTo(navBarOccupiedHeight - 1.0));
  });
}
