package com.aegisvault.aegis_vault

import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Enable FLAG_SECURE to prevent screenshots and task snapshots of sensitive vault contents
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
