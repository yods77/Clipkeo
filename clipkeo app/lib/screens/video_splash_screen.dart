import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'login_screen.dart';
import 'main_screen.dart';

/// Splash screen Clipkeo dengan logo asli berputar, lalu wordmark masuk dari kanan.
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
  late final Animation<Offset> _wordmarkSlide;
  late final Animation<double> _wordmarkOpacity;

  StreamSubscription<RemoteMessage>? _splashSubscription;
  Timer? _navigationTimer;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _listenForForegroundMessages();

    debugPrint('[ClipkeoSplash] VideoSplashScreen initState: starting logo rotation and wordmark slide.');
    _logoController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        debugPrint('[ClipkeoSplash] Logo rotation and wordmark slide completed.');
      }
    });
    _logoController.forward();
    _glowController.repeat(reverse: true);

    // Logo dan wordmark tampil utuh sebelum navigasi berikutnya.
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

    // Logo menyelesaikan satu putaran pada 72% awal animasi.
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

    // Logo membesar ketika berputar, lalu kembali ke ukuran normal.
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

    // Wordmark mulai meluncur dari kanan setelah putaran logo selesai.
    _wordmarkSlide = Tween<Offset>(
      begin: const Offset(0.65, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(
          0.72,
          1.0,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _wordmarkOpacity = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(
        0.76,
        1.0,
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
                final glowOpacity = 0.14 + (pulse * 0.07);

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final compositionWidth = math.min(
                      208.w,
                      constraints.maxWidth * 0.82,
                    ).toDouble();

                    return SizedBox(
                      width: compositionWidth,
                      height: 110.w,
                      child: ClipRect(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.center,
                          child: SizedBox(
                            width: 188.w,
                            height: 110.w,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 78.w,
                                      height: 78.w,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        clipBehavior: Clip.none,
                                        children: [
                                          Container(
                                            width: 72.w + (pulse * 5.w),
                                            height: 72.w + (pulse * 5.w),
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
                                          FadeTransition(
                                            opacity: _logoOpacity,
                                            child: Transform.rotate(
                                              angle: _rotation.value,
                                              child: Transform.scale(
                                                scale: _logoScale.value,
                                                child: SvgPicture.asset(
                                                  'assets/images/clipkeo_splash_mark.svg',
                                                  width: 56.w,
                                                  height: 56.w,
                                                  fit: BoxFit.contain,
                                                  alignment: Alignment.center,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SlideTransition(
                                      position: _wordmarkSlide,
                                      child: FadeTransition(
                                        opacity: _wordmarkOpacity,
                                        child: SvgPicture.asset(
                                          'assets/images/clipkeo_wordmark.svg',
                                          width: 101.w,
                                          height: 34.w,
                                          fit: BoxFit.contain,
                                          alignment: Alignment.centerLeft,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              clipBehavior: Clip.none,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
