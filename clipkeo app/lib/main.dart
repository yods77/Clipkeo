import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import 'screens/video_splash_screen.dart';
import 'package:firebase_core/firebase_core.dart'; // 1. Import ini
import 'package:firebase_messaging/firebase_messaging.dart'; // 2. Import ini
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/withdrawal_detail_screen.dart';
import 'package:provider/provider.dart'; // 🔥 Import Provider
import 'providers/user_provider.dart'; // 🔥 Import UserProvider yang kita buat tadi

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('[Clipkeo] Dart main() entered: Flutter engine startup.');

  // Firebase Core disiapkan sebelum Flutter UI karena splash screen
  // sudah memasang listener Firebase Messaging.
  await Firebase.initializeApp();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Jalankan Flutter secepat mungkin agar VideoSplashScreen langsung tampil.
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
      ],
      child: const MyApp(),
    ),
  );

  // Jangan menahan tampilan splash untuk dialog izin atau permintaan token FCM.
  // Jalankan setelah animasi splash mulai selesai.
  unawaited(
    Future<void>.delayed(
      const Duration(seconds: 4),
      _configureFirebaseMessaging,
    ),
  );
}

Future<void> _configureFirebaseMessaging() async {
  try {
    final messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    await messaging.getToken();
  } catch (error) {
    debugPrint('Gagal menyiapkan notifikasi Firebase: $error');
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const MethodChannel _androidLifecycleChannel =
      MethodChannel('com.clipkeo/app_lifecycle');

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<RemoteMessage>? _notificationOpenSubscription;

  @override
  void initState() {
    super.initState();
    _androidLifecycleChannel.setMethodCallHandler(_handleAndroidLifecycle);
    _setupNotificationOpenHandling();
  }

  void _setupNotificationOpenHandling() {
    _notificationOpenSubscription?.cancel();
    _notificationOpenSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen(_handleOpenedPushNotification);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        _handleOpenedPushNotification(initialMessage);
      }
    });
  }

  void _handleOpenedPushNotification(RemoteMessage message) {
    final type = (message.data['type'] ?? '').toString().toLowerCase();
    final withdrawalId = int.tryParse(
      message.data['withdrawal_id']?.toString() ??
          message.data['data_id']?.toString() ??
          '',
    );

    if (!type.contains('withdrawal') || withdrawalId == null) return;
    unawaited(_openWithdrawalAfterSplash(withdrawalId));
  }

  Future<void> _openWithdrawalAfterSplash(int withdrawalId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null || token.isEmpty) return;

      // The app replays its branded splash when Android resumes. Wait until
      // that transition has returned the authenticated user to MainScreen.
      await Future<void>.delayed(const Duration(milliseconds: 3600));
      if (!mounted) return;

      final navigator = _navigatorKey.currentState;
      if (navigator == null) return;

      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => WithdrawalDetailScreen(withdrawalId: withdrawalId),
        ),
      );
    } catch (error) {
      debugPrint('Tidak dapat membuka detail penarikan dari push: $error');
    }
  }

  Future<void> _handleAndroidLifecycle(MethodCall call) async {
    switch (call.method) {
      case 'activityResumedFromBackground':
        debugPrint('[Clipkeo] Android Activity resumed after Home/background.');
        _restartSplashScreen();
        break;
      case 'activityRelaunchedFromLauncher':
        debugPrint('[Clipkeo] Existing Android Activity received a launcher intent.');
        _restartSplashScreen();
        break;
      default:
        debugPrint('[Clipkeo] Ignored native lifecycle event: ${call.method}');
    }
  }

  void _restartSplashScreen() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final navigator = _navigatorKey.currentState;
      if (navigator == null) {
        debugPrint('[Clipkeo] Splash replay skipped: Navigator not ready.');
        return;
      }

      debugPrint('[Clipkeo] Recreating VideoSplashScreen.');
      navigator.pushAndRemoveUntil<void>(
        PageRouteBuilder<void>(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const VideoSplashScreen(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
        (route) => false,
      );
    });
  }

  @override
  void dispose() {
    _androidLifecycleChannel.setMethodCallHandler(null);
    _notificationOpenSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Setup ScreenUtil
    return ScreenUtilInit(
      designSize: const Size(375, 812), // Ukuran desain acuan
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'Clipkeo',

          // Tema Aplikasi
          theme: ThemeData(
            useMaterial3: true,
            // Pastikan kamu sudah add package google_fonts di pubspec.yaml
            textTheme: GoogleFonts.interTextTheme(
              Theme.of(context).textTheme,
            ),
            primaryTextTheme: GoogleFonts.interTextTheme(
              Theme.of(context).primaryTextTheme,
            ),
            primaryColor: const Color(0xFFFF6B6B),
            scaffoldBackgroundColor: const Color(0xFFF8F9FD),
          ),

          // Mulai dari Splash Screen Video
          home: const VideoSplashScreen(),
        );
      },
    );
  }
}

// ============================================================================
// BATAS SUCI - KODE DI BAWAH INI ADALAH KODE LAMA ANDA (TIDAK DIHAPUS)
// ============================================================================

/**
 * -- Class: DashboardScreen (Legacy/Backup) --
 * Tampilan Dashboard versi awal. 
 * Catatan: Jika Anda sudah menggunakan 'dashboard_screen.dart' yang terpisah,
 * class ini mungkin tidak terpakai, tapi saya biarkan sesuai permintaan.
 */
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  /**
   * -- Build UI --
   * Merender struktur halaman Dashboard (AppBar, Body, dan ScrollView).
   */
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      // -- AppBar Bagian Atas --
      appBar: AppBar(
        title: const Text(
          "Clipsquad Dashboard",
          style: TextStyle(color: Colors.black87),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.black87),
            onPressed: () {},
          ),
        ],
      ),

      // -- Body Scrollable --
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Halo, Clipper!",
              style: TextStyle(fontSize: 17, color: Colors.grey),
            ),
            const SizedBox(height: 5),
            const Text(
              "Overview Harian",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // -- Komponen: Kartu Saldo Utama --
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2E3192), Color(0xFF1BFFFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Total Saldo",
                        style: TextStyle(color: Colors.white70),
                      ),
                      Chip(
                        label: const Text(
                          "GOLD TIER",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: Colors.amber,
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Rp 25.450.000",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "CPM Aktif: Rp 12.500 (1.25x)",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // -- Komponen: Statistik Kecil (Row) --
            Row(
              children: [
                _buildStatCard(
                  "Views Hari Ini",
                  "12.5K",
                  Icons.remove_red_eye,
                  Colors.blue,
                ),
                const SizedBox(width: 15),
                _buildStatCard(
                  "Estimasi Cuan",
                  "Rp 150rb",
                  Icons.monetization_on,
                  Colors.green,
                ),
              ],
            ),

            const SizedBox(height: 20),

            // -- Komponen: Progress Bar Tier --
            const Text(
              "Menuju Platinum Tier",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: 0.7,
              backgroundColor: Colors.grey[300],
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.purple),
              minHeight: 8,
            ),
            const SizedBox(height: 5),
            Text(
              "Kurang 300K views lagi untuk naik level!",
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  /**
   * -- Widget Helper: Stat Card --
   * Membuat kartu statistik kecil secara modular untuk menghindari duplikasi kode.
   */
  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
