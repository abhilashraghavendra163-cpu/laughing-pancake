package com.avmapp.avm_app

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.avmapp/upi"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "launchUpi") {
                val uriString = call.argument<String>("uri")
                try {
                    val intent = Intent(Intent.ACTION_VIEW)
                    intent.data = Uri.parse(uriString)
                    val chooser = Intent.createChooser(intent, "Pay with...")
                    startActivity(chooser)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("UNAVAILABLE", "UPI apps not available.", e.message)
                }
            } else if (call.method == "launchUrl") {
                val uriString = call.argument<String>("uri")
                try {
                    val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uriString))
                    startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("UNAVAILABLE", "App not available.", e.message)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
