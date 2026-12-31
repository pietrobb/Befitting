package io.github.pietrobb.befitting.tracking

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorManager
import android.location.LocationManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import io.github.pietrobb.befitting.BuildConfig
import io.github.pietrobb.befitting.Reminders
import java.io.File
import java.util.concurrent.Executors

/** Zapnutie, obnovenie a stav sledovania; volá sa z obrazovky aj z prijímačov systému. */
object Tracking {
    const val LOCATION = Manifest.permission.ACCESS_FINE_LOCATION
    const val BACKGROUND = "android.permission.ACCESS_BACKGROUND_LOCATION" // od Androidu 10
    const val ACTIVITY = "android.permission.ACTIVITY_RECOGNITION" // od Androidu 10
    const val NOTIFICATIONS = "android.permission.POST_NOTIFICATIONS" // od Androidu 13

    private var sharedFiles: TrackWorker? = null
    private val main = Handler(Looper.getMainLooper())
    private var startedAtMs = Long.MIN_VALUE / 2

    fun tracksDir(context: Context) = File(context.filesDir, "tracks")

    /** Jedna inštancia, aby obrazovka nezmazala súbor, do ktorého služba práve píše. */
    fun files(context: Context) = sharedFiles ?: TrackWorker(
        TrackStore(tracksDir(context)),
        Executors.newSingleThreadExecutor { Thread(it, "befitting-tracks") },
    ) { main.post(it) }.also { sharedFiles = it }

    private var sharedSteps: StepDays? = null

    fun stepDays(context: Context) = sharedSteps ?: StepDays.load(context).also { sharedSteps = it }

    fun granted(context: Context, permission: String): Boolean {
        val since = when (permission) {
            BACKGROUND, ACTIVITY -> 29
            else -> 0
        }
        return Build.VERSION.SDK_INT < since ||
            context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    }

    private fun prefs(context: Context) = context.getSharedPreferences("tracking", Context.MODE_PRIVATE)

    fun isEnabled(context: Context) = prefs(context).getBoolean("enabled", false)

    fun setEnabled(context: Context, enabled: Boolean, done: () -> Unit) {
        prefs(context).edit().putBoolean("enabled", enabled).apply()
        Diag.log(context, "enabled", enabled.toString())
        if (enabled) {
            arm(context, done)
        } else {
            WalkDetector.stop(context)
            alarms(context).cancel(watchdog(context))
            val service = TrackingService.instance
            if (service != null && service.state == State.IDLE) context.stopService(Intent(context, TrackingService::class.java))
            done()
        }
    }

    /** Zapne rozpoznávanie. Bezpečné volať opakovane: po reštarte, aktualizácii aj zo strážcu. */
    fun arm(context: Context, done: () -> Unit = {}) {
        if (TrackingService.instance != null) {
            arm(context, unfinished = false)
            done()
        } else {
            files(context).hasOpen {
                arm(context, unfinished = it && TrackingService.instance == null)
                done()
            }
        }
    }

    private fun arm(context: Context, unfinished: Boolean) {
        if (unfinished) start(context, TrackingService.ACTION_WATCH)
        if (!isEnabled(context) || !granted(context, ACTIVITY)) return
        WalkDetector.start(context)
        if (TrackingService.instance == null && !unfinished) {
            start(context, TrackingService.ACTION_WATCH)
        }
        alarms(context).setInexactRepeating(
            AlarmManager.ELAPSED_REALTIME,
            SystemClock.elapsedRealtime() + AlarmManager.INTERVAL_HALF_HOUR,
            AlarmManager.INTERVAL_HALF_HOUR,
            watchdog(context),
        )
    }

    fun start(context: Context, action: String, sport: String? = null): Boolean {
        if (!granted(context, LOCATION) && !granted(context, ACTIVITY)) return false
        return try {
            context.startForegroundService(TrackingService.intent(context, action).putExtra(TrackingService.EXTRA_SPORT, sport))
            startedAtMs = SystemClock.elapsedRealtime()
            true
        } catch (e: IllegalStateException) { // Systém nedovolil spustenie z pozadia.
            Diag.log(context, "start_blocked", e.toString())
            false
        }
    }

    private fun alarms(context: Context) = context.getSystemService(AlarmManager::class.java)

    private fun watchdog(context: Context) = PendingIntent.getBroadcast(
        context, 2, Intent(context, RearmReceiver::class.java), PendingIntent.FLAG_IMMUTABLE,
    )

    fun status(context: Context): Map<String, Any?> {
        val sensors = context.getSystemService(SensorManager::class.java)
        val service = TrackingService.instance
        return mapOf(
            "flavor" to BuildConfig.FLAVOR,
            "enabled" to isEnabled(context),
            // Práve spustená služba chvíľu ešte neexistuje, obrazovka ju nesmie hlásiť ako zastavenú.
            "serviceRunning" to (service != null || SystemClock.elapsedRealtime() - startedAtMs < 5_000),
            "state" to (service?.state ?: State.IDLE).name,
            "error" to (TrackingService.lastError ?: WalkDetector.error),
            "location" to granted(context, LOCATION),
            "background" to granted(context, BACKGROUND),
            "activity" to granted(context, ACTIVITY),
            // Aj na staršom Androide bez povolenia sa dajú vypnúť v nastaveniach telefónu.
            "notifications" to context.getSystemService(NotificationManager::class.java).areNotificationsEnabled(),
            "battery" to context.getSystemService(PowerManager::class.java)
                .isIgnoringBatteryOptimizations(context.packageName),
            "gpsOn" to context.getSystemService(LocationManager::class.java)
                .isProviderEnabled(LocationManager.GPS_PROVIDER),
            "barometer" to (sensors.getDefaultSensor(Sensor.TYPE_PRESSURE) != null),
            "stepCounter" to (sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null),
            "significantMotion" to (sensors.getDefaultSensor(Sensor.TYPE_SIGNIFICANT_MOTION) != null),
            "heart" to HeartSensor.of(context).state(),
            "today" to StepDays.dayOf(System.currentTimeMillis()).toString(),
            "stepDays" to stepDays(context).days.mapKeys { it.key.toString() },
            "phone" to "${Build.MANUFACTURER} ${Build.MODEL}, Android ${Build.VERSION.RELEASE}",
            "tracksDir" to tracksDir(context).path,
        )
    }
}

/** Reštart telefónu, aktualizácia appky a polhodinový strážca. */
class RearmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Diag.log(context, "rearm", intent.action ?: "watchdog")
        val busy = goAsync() // Bez toho by systém mohol proces uspať skôr, než sa služba spustí.
        Tracking.arm(context) { busy.finish() }
        // Strážca chodí každú polhodinu bez akcie, oneskorený budík by zakaždým odložil na zajtra.
        if (intent.action != null) Reminders.arm(context)
    }
}
