import 'package:flutter/widgets.dart';

/// Detects when the app returns from a real background/hidden state.
///
/// The initial transition from detached to resumed during cold startup is
/// ignored. A splash replay is requested only after the app has been active
/// and then enters hidden, paused, or detached.
class SplashLifecycleObserver with WidgetsBindingObserver {
  SplashLifecycleObserver({required this.onResume})
      : _hasBeenResumed =
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  final VoidCallback onResume;

  bool _hasBeenResumed;
  bool _wasBackgrounded = false;

  void start() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final shouldReplaySplash = _hasBeenResumed && _wasBackgrounded;

      _hasBeenResumed = true;
      _wasBackgrounded = false;

      if (shouldReplaySplash) {
        onResume();
      }
      return;
    }

    if (_hasBeenResumed &&
        (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached)) {
      _wasBackgrounded = true;
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }
}
