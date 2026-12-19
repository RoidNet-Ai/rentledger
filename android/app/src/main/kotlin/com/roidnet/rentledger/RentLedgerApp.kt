package com.roidnet.rentledger

import android.app.Application
import android.os.Build
import java.io.File

/**
 * Diagnostic build only: records the stack trace of a process death that no
 * Dart handler can see, so the app can show it on the next launch instead of
 * leaving us guessing. Costs nothing when nothing crashes.
 */
class RentLedgerApp : Application() {
    override fun onCreate() {
        super.onCreate()
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, error ->
            try {
                val body = buildString {
                    appendLine("device: ${Build.MANUFACTURER} ${Build.MODEL}")
                    appendLine("android: ${Build.VERSION.RELEASE} (SDK ${Build.VERSION.SDK_INT})")
                    appendLine("thread: ${thread.name}")
                    appendLine("error: ${error.javaClass.name}: ${error.message}")
                    appendLine(android.util.Log.getStackTraceString(error))
                }
                File(filesDir, "native_crash.txt").writeText(body)
            } catch (_: Throwable) {
                // Never let the reporter be the reason it fails.
            }
            previous?.uncaughtException(thread, error)
        }
    }
}
