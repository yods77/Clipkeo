package com.example.clipkeo_mobile

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var wasStopped = false
    private var lifecycleChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        lifecycleChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            LIFECYCLE_CHANNEL
        )
    }

    override fun onStop() {
        wasStopped = true
        super.onStop()
    }

    override fun onResume() {
        super.onResume()

        if (wasStopped) {
            wasStopped = false
            android.util.Log.d(TAG, "Activity resumed after background; notifying Flutter.")
            lifecycleChannel?.invokeMethod("activityResumedFromBackground", null)
        }
    }

    companion object {
        private const val LIFECYCLE_CHANNEL = "com.clipkeo/app_lifecycle"
        private const val TAG = "ClipkeoLifecycle"
    }
}
