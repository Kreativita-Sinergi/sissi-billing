package com.sissi.sissi_billing_tv

import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.provider.Settings
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Badge hitung mundur kecil di pojok kanan atas yang tampil DI ATAS game
 * (input HDMI) selama menit-menit terakhir sesi. Butuh izin "tampilkan di
 * atas aplikasi lain"; tanpa izin itu semua panggilan diabaikan.
 */
object CountdownOverlay {
    private const val TAG = "SissiOverlay"
    private var root: LinearLayout? = null
    private var label: TextView? = null
    private var time: TextView? = null
    private var background: GradientDrawable? = null

    private fun dp(context: Context, v: Float) =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, context.resources.displayMetrics).toInt()

    fun show(context: Context, title: String, clock: String, urgent: Boolean): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(context)) return false
        return try {
            if (root == null) create(context.applicationContext)
            label?.text = title
            time?.text = clock
            background?.setColor(if (urgent) Color.parseColor("#F2DC2626") else Color.parseColor("#F2292E31"))
            background?.setStroke(dp(context, 2f), Color.parseColor(if (urgent) "#FFFCA5A5" else "#FFF1702C"))
            true
        } catch (e: Exception) {
            Log.w(TAG, "Overlay gagal ditampilkan", e)
            false
        }
    }

    fun hide(context: Context): Boolean {
        val view = root ?: return true
        return try {
            (context.applicationContext.getSystemService(Context.WINDOW_SERVICE) as WindowManager).removeView(view)
            true
        } catch (e: Exception) {
            Log.w(TAG, "Overlay gagal ditutup", e)
            false
        } finally {
            root = null
            label = null
            time = null
            background = null
        }
    }

    private fun create(context: Context) {
        val bg = GradientDrawable().apply { cornerRadius = dp(context, 22f).toFloat() }
        val title = TextView(context).apply {
            setTextColor(Color.parseColor("#E6FFFFFF"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.08f
        }
        val clock = TextView(context).apply {
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 34f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            fontFeatureSettings = "tnum"
        }
        val layout = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.END
            background = bg
            setPadding(dp(context, 22f), dp(context, 12f), dp(context, 22f), dp(context, 12f))
            addView(title)
            addView(clock)
        }
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.END
            x = dp(context, 40f)
            y = dp(context, 32f)
        }
        (context.getSystemService(Context.WINDOW_SERVICE) as WindowManager).addView(layout, params)
        root = layout
        label = title
        time = clock
        background = bg
    }
}
