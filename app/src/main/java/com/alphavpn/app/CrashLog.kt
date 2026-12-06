package com.alphavpn.app

import android.content.Context
import android.util.Log
import java.io.File

object CrashLog {
    private lateinit var dir: File
    fun init(ctx: Context) {
        dir = ctx.filesDir
        val prev = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { t, e ->
            try {
                File(dir, "crash.txt").writeText(
                    "thread=${t.name}\nstep=${last()}\n" + Log.getStackTraceString(e)
                )
            } catch (_: Throwable) {}
            prev?.uncaughtException(t, e)
        }
    }
    fun step(s: String) { try { File(dir, "step.txt").writeText(s) } catch (_: Throwable) {} }
    fun last(): String = try { File(dir, "step.txt").readText() } catch (_: Throwable) { "-" }
    fun readCrash(): String? = try { val f = File(dir, "crash.txt"); if (f.exists()) f.readText() else null } catch (_: Throwable) { null }
    fun clear() { try { File(dir, "crash.txt").delete() } catch (_: Throwable) {} }
}
