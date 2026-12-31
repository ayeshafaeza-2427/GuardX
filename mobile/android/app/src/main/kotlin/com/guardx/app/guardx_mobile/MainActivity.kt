package com.guardx.app.guardx_mobile

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * GuardX safe native Android bridge.
 *
 * Intentionally avoids SEND_SMS / SmsManager APIs so sideloaded builds comply with
 * Google Play Protect Enhanced Fraud Protection and Google Play SMS policies.
 * Uses Android's standard ACTION_SENDTO (smsto:) and ACTION_DIAL (tel:) intents,
 * which require zero dangerous permissions and let the user review and confirm actions.
 */
class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.guardx.app/emergency_native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openSmsComposer" -> {
                        val phones = call.argument<String>("phones") ?: ""
                        val message = call.argument<String>("message") ?: ""
                        try {
                            val intent = Intent(Intent.ACTION_SENDTO).apply {
                                data = Uri.parse("smsto:$phones")
                                putExtra("sms_body", message)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "dialEmergency" -> {
                        val number = call.argument<String>("number") ?: "112"
                        try {
                            val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:$number"))
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
