package com.alphavpn.app

import android.app.Activity
import android.app.ActivityManager
import android.app.AlertDialog
import android.app.ApplicationExitInfo
import android.content.Context
import android.os.Build
import android.widget.ScrollView
import android.widget.TextView
import java.io.PrintWriter
import java.io.StringWriter

object CrashLog {
    private const val PREFS = "alphavpn_crash"
    private const val KEY_JAVA = "java"
    private const val KEY_TS = "exit_ts"

    fun install(ctx: Context) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, error ->
            try {
                val sw = StringWriter()
                error.printStackTrace(PrintWriter(sw))
                prefs.edit()
                    .putString(KEY_JAVA, "Java-сбой в потоке " + thread.name + ":\n" + sw.toString().take(4000))
                    .commit()
            } catch (_: Throwable) { }
            previous?.uncaughtException(thread, error)
        }
    }

    private fun collect(ctx: Context): String? {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val out = StringBuilder()
        prefs.getString(KEY_JAVA, null)?.let {
            out.append(it).append("\n\n")
            prefs.edit().remove(KEY_JAVA).apply()
        }
        if (Build.VERSION.SDK_INT >= 30) {
            try {
                val am = ctx.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                val info = am.getHistoricalProcessExitReasons(ctx.packageName, 0, 1).firstOrNull()
                val interesting = listOf(
                    ApplicationExitInfo.REASON_CRASH,
                    ApplicationExitInfo.REASON_CRASH_NATIVE,
                    ApplicationExitInfo.REASON_SIGNALED,
                    ApplicationExitInfo.REASON_ANR
                )
                if (info != null && info.timestamp > prefs.getLong(KEY_TS, 0L) && info.reason in interesting) {
                    prefs.edit().putLong(KEY_TS, info.timestamp).apply()
                    out.append("Причина завершения: ").append(info.reason)
                        .append(", статус ").append(info.status).append("\n")
                        .append(info.description ?: "").append("\n")
                    val bytes = info.traceInputStream?.use { it.readBytes() }
                    if (bytes != null) {
                        val text = String(bytes, Charsets.ISO_8859_1)
                        val lines = Regex("[ -~]{6,}").findAll(text).map { it.value }.toList()
                        out.append(lines.joinToString("\n").take(4000))
                    }
                }
            } catch (_: Throwable) { }
        }
        return if (out.isBlank()) null else out.toString()
    }

    fun showIfAny(activity: Activity) {
        val report = collect(activity) ?: return
        val tv = TextView(activity)
        tv.text = report
        tv.textSize = 11f
        tv.setTextIsSelectable(true)
        tv.setPadding(32, 24, 32, 24)
        val scroll = ScrollView(activity)
        scroll.addView(tv)
        AlertDialog.Builder(activity)
            .setTitle("Отчёт о сбое")
            .setView(scroll)
            .setPositiveButton("OK", null)
            .show()
    }
}
