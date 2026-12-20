package com.sissi.sissi_billing_owner

import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * Membuka aplikasi lagi setelah pembaruan dari dalam aplikasi terpasang.
 *
 * Android 10+ sering menahan aplikasi yang membuka layarnya sendiri dari
 * latar, jadi bila notifikasi diizinkan juga dipasang notifikasi "ketuk untuk
 * membuka". [MainActivity] menghapusnya begitu aplikasi terbuka.
 */
class UpdatedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        // Sama seperti ketukan ikon di peluncur: tugas yang masih ada dipakai
        // lagi, tidak membuat salinan kedua.
        val open = (context.packageManager.getLaunchIntentForPackage(context.packageName) ?: return)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED)
        notify(context, open)
        try {
            context.startActivity(open)
        } catch (e: Exception) {
            Log.w("SissiUpdate", "Gagal membuka aplikasi setelah pembaruan", e)
        }
    }

    @SuppressLint("MissingPermission")
    private fun notify(context: Context, open: Intent) {
        val nm = NotificationManagerCompat.from(context)
        if (!nm.areNotificationsEnabled()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Pembaruan aplikasi", NotificationManager.IMPORTANCE_HIGH),
            )
        }
        val version = try {
            context.packageManager.getPackageInfo(context.packageName, 0).versionName
        } catch (_: Exception) {
            null
        }
        val tap = PendingIntent.getActivity(
            context,
            0,
            open,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        try {
            nm.notify(
                NOTIFICATION_ID,
                NotificationCompat.Builder(context, CHANNEL)
                    .setSmallIcon(android.R.drawable.stat_sys_download_done)
                    .setContentTitle("Sissi Billing sudah diperbarui")
                    .setContentText(
                        if (version != null) "Versi $version terpasang. Ketuk untuk membuka." else "Ketuk untuk membuka.",
                    )
                    .setContentIntent(tap)
                    .setAutoCancel(true)
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .build(),
            )
        } catch (e: SecurityException) {
            Log.w("SissiUpdate", "Notifikasi pembaruan ditolak", e)
        }
    }

    companion object {
        private const val CHANNEL = "app_update"
        const val NOTIFICATION_ID = 7101

        /** Dipanggil saat aplikasi terbuka: notifikasinya tidak perlu lagi. */
        fun clear(context: Context) = NotificationManagerCompat.from(context).cancel(NOTIFICATION_ID)
    }
}
