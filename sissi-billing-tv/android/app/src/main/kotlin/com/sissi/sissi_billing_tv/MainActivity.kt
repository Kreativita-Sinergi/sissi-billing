package com.sissi.sissi_billing_tv

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Activity memakai FlutterEngine yang di-cache di tingkat proses
 * ([EngineHolder]). Bila Android menghancurkan Activity saat input HDMI ada di
 * depan, isolate Dart (beserta WebSocket & timer) tetap hidup selama proses
 * dijaga oleh [KeepAliveService].
 */
class MainActivity : FlutterActivity() {
    override fun provideFlutterEngine(context: Context): FlutterEngine =
        EngineHolder.obtain(context)

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        TvChannel.attach(applicationContext, flutterEngine)
    }
}
