package com.sissi.sissi_billing_tv

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine

/** Satu FlutterEngine per proses, dipakai ulang oleh setiap MainActivity. */
object EngineHolder {
    @Volatile
    private var engine: FlutterEngine? = null

    fun obtain(context: Context): FlutterEngine =
        engine ?: synchronized(this) {
            engine ?: FlutterEngine(context.applicationContext).also { engine = it }
        }
}
