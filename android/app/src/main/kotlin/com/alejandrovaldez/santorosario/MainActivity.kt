package com.alejandrovaldez.santorosario

import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        mostrarSobreElBloqueoSiViene(intent)
    }

    // La actividad es singleTask: una alarma con la app abierta llega aquí y no a onCreate.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        mostrarSobreElBloqueoSiViene(intent)
    }

    // Al pasar a segundo plano la app deja de verse sobre el bloqueo: solo una alarma la muestra así.
    override fun onStop() {
        super.onStop()
        sobreElBloqueo(false)
    }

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

    // flutter_local_notifications pone SELECT_NOTIFICATION al tocar el aviso y también en la pantalla completa.
    private fun mostrarSobreElBloqueoSiViene(intent: Intent?) {
        if (intent?.action != "SELECT_NOTIFICATION") return
        val teclado = getSystemService(KeyguardManager::class.java)
        if (teclado.isKeyguardLocked) sobreElBloqueo(true)
    }

    @Suppress("DEPRECATION")
    private fun sobreElBloqueo(activo: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(activo)
            setTurnScreenOn(activo)
            return
        }
        val banderas =
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        if (activo) window.addFlags(banderas) else window.clearFlags(banderas)
    }

    // Desde Android 14 el permiso se puede negar aunque esté en el manifiesto.
    private fun puedeUsarPantallaCompleta(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val manager = getSystemService(NotificationManager::class.java)
        return manager.canUseFullScreenIntent()
    }
}
