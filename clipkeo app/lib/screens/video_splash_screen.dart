import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'login_screen.dart';
import 'main_screen.dart';

/// Splash screen Clipkeo dengan animasi satu logo berputar dan membesar,
/// kemudian berhenti dan kembali ke ukuran normal.
class VideoSplashScreen extends StatefulWidget {
  const VideoSplashScreen({super.key});

  @override
  State<VideoSplashScreen> createState() => _VideoSplashScreenState();
}

class _VideoSplashScreenState extends State<VideoSplashScreen>
    with TickerProviderStateMixin {
  static const Color _background = Color(0xFF000000);
  static const Color _neonGreen = Color(0xFFC8FF00);

  late final AnimationController _logoController;
  late final AnimationController _glowController;

  late final Animation<double> _rotation;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;

  StreamSubscription<RemoteMessage>? _splashSubscription;
  Timer? _navigationTimer;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _listenForForegroundMessages();

    _logoController.forward();
    _glowController.repeat(reverse: true);

    // Beri waktu agar animasi selesai dan logo sempat diam sebelum navigasi.
    _navigationTimer = Timer(
      const Duration(milliseconds: 3200),
      _navigateToNext,
    );
  }

  void _initializeAnimations() {
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    // Logo berputar satu putaran penuh pada 72% awal animasi,
    // lalu berhenti pada posisi tegak.
    _rotation = Tween<double>(
      begin: 0,
      end: math.pi * 2,
    ).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(
          0.0,
          0.72,
          curve: Curves.easeInOutCubic,
        ),
      ),
    );

    // Saat berputar logo membesar, setelah putaran selesai logo
    // mengecil kembali ke ukuran normal.
    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 1.28,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 72,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.28,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 28,
      ),
    ]).animate(_logoController);

    _logoOpacity = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(
        0.0,
        0.22,
        curve: Curves.easeOut,
      ),
    );
  }

  void _listenForForegroundMessages() {
    _splashSubscription = FirebaseMessaging.onMessage.listen((message) {
      if (!mounted || _isNavigating || message.notification == null) return;

      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: const Color(0xFF1B1F20),
          title: Text(
            message.notification?.title ?? 'Notifikasi Baru',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            message.notification?.body ?? 'Isi pesan kosong',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Tutup',
                style: TextStyle(
                  color: _neonGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _navigateToNext() async {
    if (_isNavigating) return;

    _isNavigating = true;
    _navigationTimer?.cancel();
    await _splashSubscription?.cancel();

    if (!mounted) return;

    String? token;
    try {
      final prefs = await SharedPreferences.getInstance();
      token = prefs.getString('token');
    } catch (error) {
      debugPrint('Gagal membaca sesi login: $error');
    }

    if (!mounted) return;

    final hasSession = token != null && token.trim().isNotEmpty;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => hasSession ? const MainScreen() : const LoginScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _splashSubscription?.cancel();
    _logoController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _background,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: _background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _logoController,
                _glowController,
              ]),
              builder: (context, _) {
                final pulse = _glowController.value;
                final glowSize = 126.w + (pulse * 12.w);
                final glowOpacity = 0.14 + (pulse * 0.07);

                return SizedBox(
                  width: 220.w,
                  height: 220.w,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Satu lingkaran glow hijau lembut di belakang logo.
                      Container(
                        width: glowSize,
                        height: glowSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              _neonGreen.withOpacity(glowOpacity),
                              _neonGreen.withOpacity(glowOpacity * 0.42),
                              _neonGreen.withOpacity(0),
                            ],
                            stops: const [0.0, 0.46, 1.0],
                          ),
                        ),
                      ),

                      // Satu file logo utuh: tidak dipotong dan tidak digandakan.
                      FadeTransition(
                        opacity: _logoOpacity,
                        child: Transform.rotate(
                          angle: _rotation.value,
                          child: Transform.scale(
                            scale: _logoScale.value,
                            child: Image.asset(
                              'assets/images/clipkeo_logo_mark.webp',
                              width: 112.w,
                              height: 112.w,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
