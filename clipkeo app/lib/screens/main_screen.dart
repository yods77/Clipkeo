import 'dart:async';
import 'dart:convert'; // 1. Tambahan: Buat encode JSON
import 'dart:math' as math;
import 'package:http/http.dart' as http; // 2. Tambahan: Buat Tembak API
import 'package:shared_preferences/shared_preferences.dart'; // 3. Tambahan: Ambil Token Login
import '../utils/page_switcher.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:solar_icons/solar_icons.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dashboard_screen.dart';
import 'wallet_screen.dart';
import 'notification_screen.dart';
import 'withdrawal_detail_screen.dart';
import 'profile_screen.dart';
import 'withdraw_input_screen.dart'; // 🔥 Pastikan jalurnya benar sesuai folder lo
import 'leaderboard_screen.dart';
import 'search_campaign_screen.dart';
import 'mission_screen.dart';
import '../config.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with SingleTickerProviderStateMixin {
  // Index halaman yang sedang aktif
  int _selectedIndex = 0;
  double walletBalance = 0;
  late final AnimationController _logoAnimationController;

  // Variabel untuk menyimpan 'Kuping' Notifikasi
  StreamSubscription<RemoteMessage>? _notifSubscription;
  StreamSubscription<RemoteMessage>? _openedNotificationSubscription;

  // Daftar halaman

  @override
  void initState() {
    super.initState();
    _logoAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );

    _setupNotificationListener();
    _setupNotificationOpenListener();

    // PREVIEW POPUP: hanya muncul saat debug, tidak berjalan di versi release.
    if (kDebugMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showNotificationPopup(
          title: "Submission Disetujui",
          body: 'Selamat! Submission untuk misi "Campaign Tes 2 Clipk..." telah disetujui. Reward dikirim ke Saldo Utama Anda.',
        );
      });
    }

    _syncBalance();
    _syncFcmTokenToLaravel();
   
  }

  Future<void> _syncBalance() async {
  final prefs = await SharedPreferences.getInstance();
  String? token = prefs.getString('token');

  // Debugging: Pastikan token ada
  if (token == null) {
    print("⚠️ TOKEN KOSONG: Tidak bisa tarik saldo.");
    return;
  }

  try {
    // Tembak API Profile
    final response = await http.get(
      Uri.parse("${AppConfig.baseUrl}/user"), // Pastikan AppConfig benar
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      final data = jsonResponse['data'];

      // 🔥 KUNCI KEMENANGAN:
      // Ambil 'wallet_balance'. Jika null/error, ambil 0.
      double saldoServer = double.tryParse(data['wallet_balance'].toString()) ?? 0.0;

      print("✅ SALDO ASLI DARI SERVER: Rp $saldoServer");

      if (mounted) {
        setState(() {
          walletBalance = saldoServer;
        });
      }

      // Simpan ke memori HP biar pas buka lagi gak 0
      await prefs.setDouble('user_balance', saldoServer);
    } else {
      print("❌ GAGAL TARIK SALDO. Status: ${response.statusCode}");
    }
  } catch (e) {
    print("❌ ERROR KONEKSI SALDO: $e");
  }
}

  // --- 🔥 FUNGSI BARU: KIRIM TOKEN KE LARAVEL ---
  Future<void> _syncFcmTokenToLaravel() async {
    try {
      // A. Ambil FCM Token dari Firebase
      String? fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken == null) return;

      // B. Ambil Token Login (Bearer) dari Memory HP
      final prefs = await SharedPreferences.getInstance();
      final String? authToken = prefs.getString('token');

      if (authToken == null) {
        debugPrint("❌ User belum login, batal setor token.");
        return;
      }

      // C. Tembak API Laravel
      // ⚠️ GANTI IP INI DENGAN IP LAPTOP/SERVER KAMU YANG BENAR
      final url = Uri.parse('${AppConfig.baseUrl}/update-fcm-token');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken', // Auth Sanctum
        },
        body: jsonEncode({'fcm_token': fcmToken}),
      );

      if (response.statusCode == 200) {
        debugPrint("✅ SUKSES: FCM Token tersimpan di Database Laravel!");
      } else {
        debugPrint("❌ GAGAL SYNC: ${response.body}");
      }
    } catch (e) {
      debugPrint("❌ ERROR KONEKSI: $e");
    }
  }

  // Handle notification taps from the Android notification tray.
  void _setupNotificationOpenListener() {
    _openedNotificationSubscription?.cancel();
    _openedNotificationSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen(_handleOpenedNotification);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
      if (!mounted || initialMessage == null) return;
      _handleOpenedNotification(initialMessage);
    });
  }

  void _handleOpenedNotification(RemoteMessage message) {
    final type = (message.data['type'] ?? '').toString().toLowerCase();
    final withdrawalId = int.tryParse(
      message.data['withdrawal_id']?.toString() ??
          message.data['data_id']?.toString() ??
          '',
    );

    if (type.contains('withdrawal') && withdrawalId != null) {
      _openWithdrawalDetail(withdrawalId);
    } else {
      _onItemTapped(7);
    }
  }

  void _openWithdrawalDetail(int withdrawalId) {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WithdrawalDetailScreen(withdrawalId: withdrawalId),
      ),
    );
  }

  // --- LISTENER NOTIFIKASI ---
  void _setupNotificationListener() {
    _notifSubscription?.cancel();

    _notifSubscription = FirebaseMessaging.onMessage.listen((
      RemoteMessage message,
    ) {
      if (!mounted || message.notification == null) return;

      final withdrawalId = int.tryParse(
        message.data['withdrawal_id']?.toString() ?? '',
      );

      _showNotificationPopup(
        title: message.notification!.title ?? "Notifikasi",
        body: message.notification!.body ?? "Ada pesan baru masuk.",
        withdrawalId: withdrawalId,
      );
    });
  }

  // Popup yang sama digunakan untuk notifikasi asli dan preview lokal.
  void _showNotificationPopup({
    required String title,
    required String body,
    int? withdrawalId,
  }) {
    if (!mounted) return;

    final normalizedTitle = title.toLowerCase();
    final isSuccess = normalizedTitle.contains("disetujui") ||
        normalizedTitle.contains("berhasil") ||
        normalizedTitle.contains("approved");

    const neonGreen = Color(0xFFC8FF00);

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.76),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(
          horizontal: 42.w,
          vertical: 20.h,
        ),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 13.h),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF080A08),
                Color(0xFF182006),
                Color(0xFF10130D),
                Color(0xFF070807),
              ],
              stops: [0.0, 0.38, 0.72, 1.0],
            ),
            borderRadius: BorderRadius.circular(19.r),
            border: Border.all(
              color: neonGreen.withOpacity(0.28),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: neonGreen.withOpacity(0.07),
                blurRadius: 22,
                spreadRadius: 1,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.42),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: neonGreen.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(13.r),
                      border: Border.all(
                        color: neonGreen.withOpacity(0.30),
                      ),
                    ),
                    child: Icon(
                      isSuccess
                          ? Icons.check_circle_rounded
                          : Icons.notifications_active_rounded,
                      color: neonGreen,
                      size: 21.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "PEMBERITAHUAN",
                          style: TextStyle(
                            color: const Color(0xFFA5AD91),
                            fontSize: 7.5.sp,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            height: 1.18,
                          ),
                        ),
                        if (isSuccess) ...[
                          SizedBox(height: 5.h),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 7.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: neonGreen.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(30.r),
                              border: Border.all(
                                color: neonGreen.withOpacity(0.28),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_rounded,
                                  color: neonGreen,
                                  size: 9.sp,
                                ),
                                SizedBox(width: 3.w),
                                Text(
                                  "BERHASIL",
                                  style: TextStyle(
                                    color: neonGreen,
                                    fontSize: 7.sp,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.55,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 13.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: 11.w,
                  vertical: 10.h,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF080A08).withOpacity(0.58),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: neonGreen.withOpacity(0.13),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(dialogContext).size.height * 0.34,
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      body,
                      style: TextStyle(
                        color: const Color(0xFFD0D4C8),
                        fontSize: 11.sp,
                        height: 1.45,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 11.h),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (withdrawalId != null) ...[
                      SizedBox(
                        height: 32.h,
                        child: TextButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            _openWithdrawalDetail(withdrawalId);
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: neonGreen,
                            padding: EdgeInsets.symmetric(horizontal: 10.w),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Lihat Detail',
                            style: TextStyle(
                              fontSize: 9.5.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 5.w),
                    ],
                    SizedBox(
                      height: 32.h,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: neonGreen,
                          foregroundColor: const Color(0xFF11150A),
                          elevation: 0,
                          padding: EdgeInsets.symmetric(horizontal: 18.w),
                          minimumSize: Size(0, 32.h),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9.r),
                          ),
                        ),
                        child: Text(
                          "Tutup",
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _notifSubscription?.cancel();
    _openedNotificationSubscription?.cancel();
    _logoAnimationController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    if (index == 1 || index == 6) {
      _syncBalance();
    }
  }

  void _handleLogoSearchTap() {
    if (_logoAnimationController.isAnimating) return;

    _logoAnimationController.forward(from: 0).whenComplete(() {
      if (mounted) _onItemTapped(2);
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _pages = [
      DashboardScreen(
        onShowSearch: () => _onItemTapped(2),
        onShowNotification: () => _onItemTapped(7),
      ), // Index 0
      WalletScreen(onShowWithdraw: () => _onItemTapped(6)),
      SearchCampaignScreen(onBack: () => _onItemTapped(0)),
      MissionScreen(onBack: () => _onItemTapped(0)),
      ProfileScreen(onShowNotification: () => _onItemTapped(7)), // Index 4
      LeaderboardScreen(onBack: () => _onItemTapped(0)),
      WithdrawInputScreen(
        maxBalance: walletBalance, // Ambil variabel saldo lo
        payoutMethods: const [], // Data bank lo
        onBack: () => _onItemTapped(1), // Balik ke Dompet (Index 1)
      ),
      NotificationScreen(onBack: () => _onItemTapped(0)),
    ];
    return Scaffold(
      backgroundColor: const Color(0xFF08090B),

      // --- BODY UTAMA ---
      // --- BODY UTAMA DENGAN ANIMASI ---
      body: PageSwitcher(
        index: _selectedIndex,
        child: _pages[_selectedIndex],
      ),
      // --- TOMBOL TENGAH: LOGO CLIPKEO DENGAN ANIMASI ---
      floatingActionButton: _selectedIndex == 7 ? null : AnimatedBuilder(
        animation: _logoAnimationController,
        builder: (context, child) {
          final pulse = math.sin(_logoAnimationController.value * math.pi);
          final rotation =
              0.16 * math.sin(_logoAnimationController.value * math.pi * 2);

          return Container(
            height: 50.w,
            width: 50.w,
            margin: EdgeInsets.only(top: 10.h),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFC8FF00).withOpacity(0.4 + pulse * 0.4),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFC8FF00).withOpacity(0.12 + pulse * 0.22),
                  blurRadius: 15 + pulse * 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: FloatingActionButton(
              onPressed: _handleLogoSearchTap,
              backgroundColor: const Color(0xFF111111),
              elevation: 0,
              shape: const CircleBorder(),
              child: Transform.rotate(
                angle: rotation,
                child: Transform.scale(
                  scale: 1 + pulse * 0.16,
                  child: Image.asset(
                    'assets/images/clipkeo_logo_mark.webp',
                    width: 31.w,
                    height: 31.w,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // --- NAVBAR BAWAH (SOLAR ICONS) ---
      bottomNavigationBar: _selectedIndex == 7 ? null : Container(
        // Give BottomAppBar enough room for its notch and navigation labels.
        height: 84.h,
        decoration: BoxDecoration(
          color: const Color.fromARGB(0, 255, 255, 255),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          notchMargin: 8.0,
          color: const Color(0xFF111111),
          elevation: 0,
          surfaceTintColor: Colors.white,
          padding: EdgeInsets.zero,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // --- KIRI ---
                Row(
                  children: [
                    _buildNavItem(
                      0,
                      "Beranda",
                      SolarIconsOutline.home2,
                      SolarIconsBold.home2,
                    ),
                    SizedBox(width: 10.w),
                    _buildNavItem(
                      1,
                      "Dompet",
                      SolarIconsOutline.walletMoney,
                      SolarIconsBold.walletMoney,
                    ),
                  ],
                ),

                // --- SPASI TENGAH ---
                SizedBox(width: 40.w),

                // --- KANAN ---
                Row(
                  children: [
                    _buildNavItem(
                      3,
                      "Submissions",
                      SolarIconsOutline.clipboardList,
                      SolarIconsBold.clipboardList,
                    ),
                    SizedBox(width: 10.w),
                    _buildNavItem(
                      4,
                      "Profil",
                      SolarIconsOutline.user,
                      SolarIconsBold.user,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- HELPER FUNCTION ---
  Widget _buildNavItem(
    int index,
    String label,
    IconData iconOutline,
    IconData iconBold,
  ) {
    bool isActive = _selectedIndex == index;
    if (_selectedIndex == 5 && index == 0) isActive = false;

    return GestureDetector(
      onTap: () => _onItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 70.w,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? iconBold : iconOutline,
              color: isActive ? const Color(0xFFC8FF00) : Colors.grey[400],
              size: 24.sp,
            ),
            SizedBox(height: 2.h),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isActive ? const Color(0xFFC8FF00) : Colors.grey[400],
                fontSize: 10.sp,
                height: 1,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
