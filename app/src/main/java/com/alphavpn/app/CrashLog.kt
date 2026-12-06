package com.alphavpn.app

import java.io.File
import android.content.Context

object CrashLog {
    private lateinit var crashFile: File
    private lateinit var stepFile: File

    fun init(context: Context) {
        crashFile = File(context.filesDir, "crash.log")
        stepFile = File(context.filesDir, "step.txt")
    }

    fun step(stepName: String) {
        try {
            stepFile.writeText(stepName)
        } catch (e: Exception) {
            // РРіРЅРѕСЂРёСЂСѓРµРј РѕС€РёР±РєРё Р·Р°РїРёСЃРё
        }
    }

    fun readCrash(): String? {
        return try {
            if (crashFile.exists()) {
                crashFile.readText()
            } else {
                null
            }
        } catch (e: Exception) {
            null
        }
    }

    fun last(): String? {
        return try {
            if (stepFile.exists()) {
                stepFile.readText()
            } else {
                null
            }
        } catch (e: Exception) {
            null
        }
    }

    fun clear() {
        try {
            if (crashFile.exists()) crashFile.delete()
            if (stepFile.exists()) stepFile.delete()
        } catch (e: Exception) {
            // РРіРЅРѕСЂРёСЂСѓРµРј РѕС€РёР±РєРё СѓРґР°Р»РµРЅРёСЏ
        }
    }
}