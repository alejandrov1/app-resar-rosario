package com.alejandrovaldez.santorosario

import android.app.NotificationManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // El plugin de notificaciones solo pide el permiso de pantalla completa; aquí se consulta.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "santo_rosario/pantalla_completa")
            .setMethodCallHandler { call, result ->
                if (call.method == "puedeUsar") {
                    result.success(puedeUsarPantallaCompleta())
                } else {
                    result.notImplemented()
                }
            }
    }

    // Desde Android 14 el permiso se puede negar aunque esté en el manifiesto.
    private fun puedeUsarPantallaCompleta(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val manager = getSystemService(NotificationManager::class.java)
        return manager.canUseFullScreenIntent()
    }
}
