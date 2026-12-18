package com.sissi.sissi_billing_tv

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Membuka aplikasi setelah TV menyala atau setelah pembaruan terpasang.
 * Android 10+ hanya mengizinkan ini bila izin "Tampilkan di atas aplikasi
 * lain" sudah diberikan.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action !in OPEN_ON) return
        try {
            context.startActivity(
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        } catch (e: Exception) {
            Log.w("SissiTv", "Gagal membuka aplikasi saat boot", e)
        }
    }

    private companion object {
        val OPEN_ON = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
        )
    }
}
