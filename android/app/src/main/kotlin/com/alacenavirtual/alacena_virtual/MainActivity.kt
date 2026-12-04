package com.alacenavirtual.alacena_virtual

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val SECURITY_CHANNEL = "com.alacenavirtual/security"
    }

    private var screenProtectionEnabled = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android 13+ (API 33+): protege la vista previa en el selector de apps recientes
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setScreenProtection" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        applyScreenProtection(enabled)
                        result.success(true)
                    }
                    "getSecurityStatus" -> {
                        result.success(
                            mapOf(
                                "sdkInt" to Build.VERSION.SDK_INT,
                                "recentsProtected" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU),
                                "screenProtectionEnabled" to screenProtectionEnabled,
                                "hardwareKeystoreSupported" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M),
                            )
                        )
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun applyScreenProtection(enabled: Boolean) {
        screenProtectionEnabled = enabled
        runOnUiThread {
            if (enabled) {
                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            } else {
                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                // Siempre oculta la miniatura sensible en Recientes en Android 13-16+
                setRecentsScreenshotEnabled(false)
            }
        }
    }
}
