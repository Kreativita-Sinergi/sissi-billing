package com.sissi.sissi_billing_tv

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Membuka aplikasi setelah TV menyala. Android 10+ hanya mengizinkan ini bila
 * izin "Tampilkan di atas aplikasi lain" sudah diberikan.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED && action != Intent.ACTION_LOCKED_BOOT_COMPLETED) return
        try {
            context.startActivity(
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        } catch (e: Exception) {
            Log.w("SissiTv", "Gagal membuka aplikasi saat boot", e)
        }
    }
}
