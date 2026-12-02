package com.example.clipkeo_mobile

import android.content.Intent
import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var wasStopped = false
    private var lifecycleChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.d(TAG, "onCreate: new Activity instance. savedState=${savedInstanceState != null}")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        lifecycleChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            LIFECYCLE_CHANNEL
        )
        Log.d(TAG, "Flutter lifecycle MethodChannel configured.")
    }

    override fun onStop() {
        wasStopped = true
        Log.d(TAG, "onStop: Activity moved out of foreground.")
        super.onStop()
    }

    override fun onResume() {
        super.onResume()

        if (wasStopped) {
            wasStopped = false
            Log.d(TAG, "onResume: Activity returned from Home/background.")
            lifecycleChannel?.invokeMethod("activityResumedFromBackground", null)
        } else {
            Log.d(TAG, "onResume: initial/ordinary Activity resume.")
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)

        val isLauncherIntent =
            intent.action == Intent.ACTION_MAIN &&
            intent.hasCategory(Intent.CATEGORY_LAUNCHER)

        Log.d(TAG, "onNewIntent: action=${intent.action}, launcher=$isLauncherIntent")

        if (isLauncherIntent) {
            // Avoid firing both launcher and background-resume callbacks for one launch.
            wasStopped = false
            lifecycleChannel?.invokeMethod("activityRelaunchedFromLauncher", null)
        }
    }

    override fun onDestroy() {
        Log.d(TAG, "onDestroy: Activity instance destroyed.")
        super.onDestroy()
    }

    companion object {
        private const val LIFECYCLE_CHANNEL = "com.clipkeo/app_lifecycle"
        private const val TAG = "ClipkeoLifecycle"
    }
}
