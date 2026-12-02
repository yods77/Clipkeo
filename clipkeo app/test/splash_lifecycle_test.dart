import 'package:clipkeo/utils/splash_lifecycle_observer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('replays splash after the app returns from paused state', () {
    var replayCount = 0;
    final observer = SplashLifecycleObserver(onResume: () => replayCount++);
    observer.start();
    addTearDown(observer.dispose);

    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    observer.didChangeAppLifecycleState(AppLifecycleState.paused);
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);

    expect(replayCount, 1);
  });

  test('replays splash after the app returns from hidden state', () {
    var replayCount = 0;
    final observer = SplashLifecycleObserver(onResume: () => replayCount++);
    observer.start();
    addTearDown(observer.dispose);

    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    observer.didChangeAppLifecycleState(AppLifecycleState.hidden);
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);

    expect(replayCount, 1);
  });

  test('does not replay splash for a temporary inactive state', () {
    var replayCount = 0;
    final observer = SplashLifecycleObserver(onResume: () => replayCount++);
    observer.start();
    addTearDown(observer.dispose);

    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    observer.didChangeAppLifecycleState(AppLifecycleState.inactive);
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);

    expect(replayCount, 0);
  });
}
