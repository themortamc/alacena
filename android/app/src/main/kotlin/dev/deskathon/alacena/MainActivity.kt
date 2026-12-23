package dev.deskathon.alacena

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Si Android recreó la pantalla (o se vuelve desde recientes), el toque
        // en el widget ya se atendió: no hay que abrir la cámara otra vez.
        val old = savedInstanceState != null ||
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (old && intent.action == ACTION_CAMERA) intent.action = Intent.ACTION_MAIN
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "morfometro/widgets").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        refreshWidgets(applicationContext)
                        result.success(null)
                    }
                    // true una sola vez por toque en "foto" del widget.
                    "takeCamera" -> {
                        val asked = intent.action == ACTION_CAMERA
                        if (asked) intent.action = Intent.ACTION_MAIN
                        result.success(asked)
                    }
                    // Pide a la pantalla de inicio agregar un widget; false si no lo permite.
                    "pin" -> result.success(pinWidget(applicationContext, call.arguments as? String))
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == ACTION_CAMERA) channel?.invokeMethod("camera", null)
    }

    companion object {
        const val ACTION_CAMERA = "dev.deskathon.alacena.CAMARA"
    }
}
