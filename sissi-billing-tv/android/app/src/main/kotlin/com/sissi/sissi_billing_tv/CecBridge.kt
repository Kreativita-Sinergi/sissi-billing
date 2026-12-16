package com.sissi.sissi_billing_tv

import android.util.Log
import java.io.File
import java.util.concurrent.Callable
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * HDMI-CEC dari STB. Android hanya memberi API CEC ke aplikasi sistem, jadi
 * jalurnya: node kernel Amlogic (banyak dipakai STB IndiHome), langsung bila
 * terbuka atau lewat `su` bila STB ter-root. Selain itu tidak bisa.
 */
object CecBridge {
    private const val TAG = "SissiCec"
    private const val NODE = "/sys/class/cec/cmd"
    private const val SU_TIMEOUT_SEC = 6L
    private val FRAME = Regex("^[0-9a-f]{2}( [0-9a-f]{2}){0,15}$")

    fun send(frames: List<String>, oneTouchPlay: Boolean): Boolean {
        if (frames.isEmpty() || frames.any { !FRAME.matches(it) }) return false
        val commands = frames.map { f -> f.split(' ').joinToString(" ") { "0x$it" } }
        return writeNode(commands) || viaRoot(commands, oneTouchPlay)
    }

    private fun writeNode(commands: List<String>): Boolean {
        val node = File(NODE)
        if (!node.canWrite()) return false
        return try {
            commands.forEach { node.writeText(it) }
            true
        } catch (e: Exception) {
            Log.w(TAG, "Gagal menulis $NODE", e)
            false
        }
    }

    private fun viaRoot(commands: List<String>, oneTouchPlay: Boolean): Boolean {
        val writes = commands.joinToString(" && ") { "echo '$it' > $NODE" }
        val fallback = if (oneTouchPlay) "cmd hdmi_control onetouchplay" else "exit 1"
        val script = "if [ -e $NODE ]; then $writes; else $fallback; fi\nexit \$?\n"
        val process = try {
            ProcessBuilder("su").redirectErrorStream(true).start()
        } catch (e: Exception) {
            return false // STB tidak ter-root.
        }
        // Process.waitFor(timeout) baru ada di API 26.
        val executor = Executors.newSingleThreadExecutor()
        return try {
            process.outputStream.use { it.write(script.toByteArray()) }
            executor.submit(Callable { process.waitFor() }).get(SU_TIMEOUT_SEC, TimeUnit.SECONDS) == 0
        } catch (e: Exception) {
            Log.w(TAG, "Perintah CEC lewat su gagal", e)
            false
        } finally {
            process.destroy()
            executor.shutdownNow()
        }
    }
}
