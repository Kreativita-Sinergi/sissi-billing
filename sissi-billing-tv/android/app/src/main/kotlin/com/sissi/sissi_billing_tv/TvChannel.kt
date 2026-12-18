package com.sissi.sissi_billing_tv

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.media.tv.TvContract
import android.media.tv.TvInputInfo
import android.media.tv.TvInputManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.widget.Toast
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/** MethodChannel `sissi/tv`: jembatan ke fitur Android TV. */
object TvChannel {
    private const val CHANNEL = "sissi/tv"
    private const val TAG = "SissiTv"

    fun attach(context: Context, engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "openHdmi" -> result.success(openHdmi(context, call.argument<String>("inputId")))
                "listHdmiInputs" -> result.success(listHdmiInputs(context))
                "bringToFront" -> result.success(bringToFront(context))
                "sendCec" -> {
                    val frames = call.argument<List<String>>("frames").orEmpty()
                    val oneTouchPlay = call.argument<Boolean>("oneTouchPlay") ?: false
                    // Bisa menunggu `su`, jadi tidak boleh di thread utama.
                    thread(name = "sissi-cec") {
                        val ok = CecBridge.send(frames, oneTouchPlay)
                        Handler(Looper.getMainLooper()).post { result.success(ok) }
                    }
                }
                "showToast" -> {
                    val text = call.argument<String>("text") ?: call.arguments as? String ?: ""
                    Toast.makeText(context, text, Toast.LENGTH_LONG).show()
                    result.success(true)
                }
                "showCountdown" -> result.success(
                    CountdownOverlay.show(
                        context,
                        call.argument<String>("title") ?: "",
                        call.argument<String>("clock") ?: "",
                        call.argument<Boolean>("urgent") ?: false,
                    ),
                )
                "hideCountdown" -> result.success(CountdownOverlay.hide(context))
                "canDrawOverlays" -> result.success(canDrawOverlays(context))
                "requestOverlayPermission" -> result.success(requestOverlayPermission(context))
                "startKeepAlive" -> result.success(KeepAliveService.start(context))
                "installApk" -> result.success(ApkInstaller.install(context, call.argument<String>("path")!!))
                "stopKeepAlive" -> {
                    KeepAliveService.stop(context)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Input passthrough (HDMI dulu) yang bisa dibuka lewat aplikasi TV bawaan. */
    private fun hdmiInputs(context: Context): List<TvInputInfo> {
        val manager = context.getSystemService(Context.TV_INPUT_SERVICE) as? TvInputManager
            ?: return emptyList()
        val passthrough = manager.tvInputList.filter { it.isPassthroughInput }
        val hdmi = passthrough.filter { it.type == TvInputInfo.TYPE_HDMI }
        return hdmi.ifEmpty { passthrough }
    }

    /** Daftar input HDMI untuk dipilih kasir: `[{id, label}]`. */
    private fun listHdmiInputs(context: Context): List<Map<String, String>> = try {
        hdmiInputs(context).map { input ->
            // Label buatan pemilik TV ("PS5") lebih jelas daripada "HDMI 2".
            val custom = input.loadCustomLabel(context)?.toString().orEmpty()
            val label = custom.ifBlank { input.loadLabel(context)?.toString().orEmpty() }
            mapOf("id" to input.id, "label" to label.ifBlank { input.id })
        }
    } catch (e: Exception) {
        Log.w(TAG, "Gagal membaca daftar input HDMI", e)
        emptyList()
    }

    /**
     * Buka input HDMI lewat aplikasi TV bawaan: [inputId] bila diberikan dan
     * masih ada di TV, selain itu input HDMI pertama.
     */
    private fun openHdmi(context: Context, inputId: String?): Boolean {
        return try {
            val inputs = hdmiInputs(context)
            val input = inputs.firstOrNull { !inputId.isNullOrEmpty() && it.id == inputId }
                ?: inputs.firstOrNull()
                ?: return false
            val uri: Uri = TvContract.buildChannelUriForPassthroughInput(input.id)
            val intent = Intent(Intent.ACTION_VIEW, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            Log.w(TAG, "Tidak ada aplikasi untuk membuka input HDMI", e)
            false
        } catch (e: Exception) {
            Log.w(TAG, "Gagal membuka HDMI", e)
            false
        }
    }

    private fun bringToFront(context: Context): Boolean {
        return try {
            val intent = Intent(context, MainActivity::class.java).addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
            )
            context.startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w(TAG, "Gagal membawa aplikasi ke depan", e)
            false
        }
    }

    private fun canDrawOverlays(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)

    private fun requestOverlayPermission(context: Context): Boolean {
        if (canDrawOverlays(context)) return true
        val withPackage = Intent(
            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
            Uri.parse("package:${context.packageName}"),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            context.startActivity(withPackage)
            true
        } catch (e: ActivityNotFoundException) {
            // Sebagian Android TV tidak punya layar per-aplikasi; buka daftar umumnya.
            try {
                context.startActivity(
                    Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
                true
            } catch (e2: Exception) {
                Log.w(TAG, "Layar izin overlay tidak tersedia", e2)
                false
            }
        }
    }
}
