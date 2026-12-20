package com.sissi.sissi_billing_owner

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.core.content.FileProvider
import java.io.File

/**
 * Membuka layar pemasangan Android untuk APK pembaruan yang sudah diunduh ke
 * cache/updates/. Pengguna tetap menekan "Instal" sendiri — Android tidak
 * mengizinkan aplikasi biasa memasang tanpa konfirmasi.
 */
object ApkInstaller {
    /**
     * "started": layar pemasangan terbuka. "permission": izin "Instal aplikasi
     * tak dikenal" belum ada; Setelan sudah dibuka. "error": gagal.
     */
    fun install(context: Context, path: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !context.packageManager.canRequestPackageInstalls()
        ) {
            return if (openUnknownSources(context)) "permission" else "error"
        }
        return try {
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.updates", File(path))
            val intent = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            // Dari Activity, pemasang dibuka di tugas aplikasi ini: setelah
            // selesai atau dibatalkan, pengguna kembali ke aplikasi.
            if (context !is Activity) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            "started"
        } catch (e: Exception) {
            Log.w("SissiUpdate", "Gagal membuka pemasang APK", e)
            "error"
        }
    }

    private fun openUnknownSources(context: Context): Boolean {
        val intents = listOf(
            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${context.packageName}")),
            // Sebagian TV box tidak punya layar izin per aplikasi.
            Intent(Settings.ACTION_SECURITY_SETTINGS),
        )
        for (intent in intents) {
            try {
                context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (_: ActivityNotFoundException) {
            }
        }
        return false
    }
}
