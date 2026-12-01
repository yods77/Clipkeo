import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/clipkeo_logo.dart';
import 'login_screen.dart';
import 'main_screen.dart';

/// Animated Clipkeo splash screen.
///
/// The legacy class name is intentionally retained so main.dart and the
/// existing app entry point do not need to change.
class VideoSplashScreen extends StatefulWidget {
  const VideoSplashScreen({super.key});

  @override
  State<VideoSplashScreen> createState() => _VideoSplashScreenState();
}

class _VideoSplashScreenState extends State<VideoSplashScreen>
    with TickerProviderStateMixin {
  static const Color _background = Color(0xFF08090B);
  static const Color _neonGreen = Color(0xFFC8FF00);

  late final AnimationController _introController;
  late final AnimationController _pulseController;

  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _taglineSlide;

  StreamSubscription<RemoteMessage>? _splashSubscription;
  Timer? _navigationTimer;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _listenForForegroundMessages();

    _introController.forward();
    _pulseController.repeat(reverse: true);

    // Give the complete logo animation time to play before routing the user.
    _navigationTimer = Timer(
      const Duration(milliseconds: 3200),
      _navigateToNext,
    );
  }

  void _initializeAnimations() {
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );

    _logoOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.58, curve: Curves.easeOut),
    );

    _logoScale = Tween<double>(
      begin: 0.76,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.72, curve: Curves.easeOutBack),
      ),
    );

    _taglineOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.48, 0.92, curve: Curves.easeOut),
    );

    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.42, 0.95, curve: Curves.easeOutCubic),
      ),
    );
  }

  void _listenForForegroundMessages() {
    _splashSubscription = FirebaseMessaging.onMessage.listen((message) {
      if (!mounted || _isNavigating || message.notification == null) return;

      debugPrint(
        'Pesan Masuk di Splash: ${message.notification?.title}',
      );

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
    _introController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: _background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.12),
                    radius: 1.15,
                    colors: [
                      Color(0xFF151C08),
                      _background,
                    ],
                    stops: [0.0, 1.0],
                  ),
                ),
              ),

              // Soft ambient light in the background.
              Positioned(
                top: -100.h,
                right: -105.w,
                child: _buildAmbientGlow(230.w),
              ),
              Positioned(
                bottom: -130.h,
                left: -115.w,
                child: _buildAmbientGlow(250.w),
              ),

              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FadeTransition(
                        opacity: _logoOpacity,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              final pulse = _pulseController.value;
                              final glowOpacity = 0.10 + (pulse * 0.10);

                              return Container(
                                width: 310.w,
                                height: 132.h,
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      _neonGreen.withOpacity(glowOpacity),
                                      _neonGreen.withOpacity(0),
                                    ],
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: child,
                              );
                            },
                            child: ClipkeoLogo(
                              markWidth: 76.w,
                              markHeight: 70.w,
                              fontSize: 39.sp,
                              spacing: 11.w,
                              textColor: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: 12.h),

                      SlideTransition(
                        position: _taglineSlide,
                        child: FadeTransition(
                          opacity: _taglineOpacity,
                          child: Column(
                            children: [
                              Text(
                                'MONETIZE YOUR CREATIVITY',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.68),
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 2.1,
                                ),
                              ),
                              SizedBox(height: 17.h),
                              Container(
                                width: 34.w,
                                height: 3.h,
                                decoration: BoxDecoration(
                                  color: _neonGreen,
                                  borderRadius: BorderRadius.circular(10.r),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _neonGreen.withOpacity(0.45),
                                      blurRadius: 12,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Positioned(
                left: 0,
                right: 0,
                bottom: 38.h,
                child: FadeTransition(
                  opacity: _taglineOpacity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 23.w,
                        height: 23.w,
                        child: const CircularProgressIndicator(
                          color: _neonGreen,
                          backgroundColor: Color(0xFF252A22),
                          strokeWidth: 2.2,
                        ),
                      ),
                      SizedBox(height: 13.h),
                      Text(
                        'MENYIAPKAN APLIKASI',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.34),
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmbientGlow(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _neonGreen.withOpacity(0.075),
            blurRadius: size * 0.48,
            spreadRadius: size * 0.10,
          ),
        ],
      ),
    );
  }
}
