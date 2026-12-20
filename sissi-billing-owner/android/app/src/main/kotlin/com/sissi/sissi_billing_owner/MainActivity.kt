package com.sissi.sissi_billing_owner

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.print.PrintAttributes
import android.print.PrintManager
import android.provider.Settings
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.UUID
import java.util.concurrent.Executors

/** Printer struk: Bluetooth klasik (SPP), aplikasi RawBT, atau dialog cetak Android. */
class MainActivity : FlutterActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var afterPermission: ((Boolean) -> Unit)? = null

    // WebView harus tetap hidup sampai dokumen cetaknya selesai dibuat.
    private var printView: WebView? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sissi_billing_owner/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "bonded" -> withBluetooth(result) { bonded(result) }
                    "printBluetooth" -> withBluetooth(result) {
                        printBluetooth(call.argument("address")!!, call.argument("data")!!, result)
                    }
                    "printRawBt" -> result.success(printRawBt(call.argument("data")!!))
                    "printHtml" -> printHtml(call.argument("title")!!, call.argument("html")!!, result)
                    "installApk" -> result.success(ApkInstaller.install(this, call.argument("path")!!))
                    "bluetoothSettings" -> {
                        startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onResume() {
        super.onResume()
        UpdatedReceiver.clear(this)
    }

    override fun onDestroy() {
        io.shutdown()
        super.onDestroy()
    }

    private val adapter
        get() = (getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter

    /** Jalankan [block] bila izin Bluetooth ada dan Bluetooth menyala. */
    private fun withBluetooth(result: MethodChannel.Result, block: () -> Unit) {
        val go = {
            val a = adapter
            when {
                a == null -> result.error("unsupported", null, null)
                !a.isEnabled -> result.error("off", null, null)
                else -> block()
            }
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) == PackageManager.PERMISSION_GRANTED
        ) {
            go()
            return
        }
        // Hanya satu permintaan izin sekaligus.
        afterPermission?.invoke(false)
        afterPermission = { ok -> if (ok) go() else result.error("permission", null, null) }
        requestPermissions(arrayOf(Manifest.permission.BLUETOOTH_CONNECT), REQ_BLUETOOTH)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code != REQ_BLUETOOTH) return
        val next = afterPermission
        afterPermission = null
        next?.invoke(results.firstOrNull() == PackageManager.PERMISSION_GRANTED)
    }

    @SuppressLint("MissingPermission")
    private fun bonded(result: MethodChannel.Result) {
        result.success(
            adapter!!.bondedDevices.map { mapOf("name" to (it.name ?: it.address), "address" to it.address) },
        )
    }

    @SuppressLint("MissingPermission")
    private fun printBluetooth(address: String, data: ByteArray, result: MethodChannel.Result) {
        io.execute {
            try {
                adapter!!.getRemoteDevice(address).createRfcommSocketToServiceRecord(SPP).use { socket ->
                    socket.connect()
                    // Potongan kecil: penyangga printer murah mudah penuh.
                    var i = 0
                    while (i < data.size) {
                        val n = minOf(512, data.size - i)
                        socket.outputStream.write(data, i, n)
                        socket.outputStream.flush()
                        i += n
                        Thread.sleep(20)
                    }
                    // Menutup koneksi terlalu cepat memotong akhir struk.
                    Thread.sleep(600)
                }
                main.post { result.success(null) }
            } catch (e: Exception) {
                main.post { result.error("io", e.message, null) }
            }
        }
    }

    private fun printRawBt(base64: String): Boolean = try {
        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("rawbt:base64,$base64")).setPackage("ru.a402d.rawbtprinter"))
        true
    } catch (_: ActivityNotFoundException) {
        false
    }

    private fun printHtml(title: String, html: String, result: MethodChannel.Result) {
        val view = WebView(this)
        printView = view
        view.webViewClient = object : WebViewClient() {
            override fun onPageFinished(v: WebView, url: String?) {
                if (printView !== v) return
                (getSystemService(Context.PRINT_SERVICE) as PrintManager)
                    .print(title, v.createPrintDocumentAdapter(title), PrintAttributes.Builder().build())
            }
        }
        view.loadDataWithBaseURL(null, html, "text/html", "utf-8", null)
        result.success(null)
    }

    private companion object {
        const val REQ_BLUETOOTH = 7001
        val SPP: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
    }
}
