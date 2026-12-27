package io.github.pietrobb.befitting.tracking

import android.app.ActivityManager
import android.content.Context
import android.os.BatteryManager
import android.os.Build
import java.io.File
import java.io.IOException

/**
 * Denník udalostí pre terénne testy (T9, T11, T14), bez polohy. Riadok:
 * čas UTC ms;udalosť;podrobnosti;batéria %;zostatok batérie µAh;nabíja sa 0/1
 */
object Diag {
    private const val MAX_BYTES = 2_000_000L

    fun file(context: Context) = File(context.filesDir, "diag.csv")

    fun log(context: Context, event: String, detail: String) {
        val b = context.getSystemService(BatteryManager::class.java)
        val percent = b.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        val charge = b.getIntProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER)
        val clean = detail.replace(';', ',').replace('\n', ' ')
        val f = file(context)
        try {
            if (f.length() > MAX_BYTES) f.renameTo(File(context.filesDir, "diag-old.csv"))
            f.appendText("${System.currentTimeMillis()};$event;$clean;$percent;$charge;${if (b.isCharging) 1 else 0}\n")
        } catch (e: IOException) {
            android.util.Log.w("Befitting", "diag", e) // Plný disk nesmie zhodiť záznam.
        }
    }

    /** Prečo systém naposledy ukončil proces appky. */
    fun lastExit(context: Context): String {
        if (Build.VERSION.SDK_INT < 30) return ""
        val exit = context.getSystemService(ActivityManager::class.java)
            .getHistoricalProcessExitReasons(null, 0, 1).firstOrNull() ?: return ""
        return "last_exit reason=${exit.reason} at=${exit.timestamp} ${exit.description ?: ""}"
    }
}
