package io.github.pietrobb.befitting.tracking

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.TriggerEvent
import android.hardware.TriggerEventListener
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import io.github.pietrobb.befitting.MainActivity
import io.github.pietrobb.befitting.R
import io.github.pietrobb.befitting.text

/**
 * Služba v popredí: spája senzory telefónu so stavovým automatom a zapisuje trasu.
 *
 * Pri zapnutej automatike beží stále a na kroky čaká sama. Služby Google Play (zostava play) chôdzu
 * po dome nemusia ohlásiť vôbec, sú preto len druhý signál.
 * Automat beží na hlavnom vlákne, súbory trás na svojom ([TrackWorker]), zámky preto netreba.
 */
class TrackingService : Service(), SensorEventListener, LocationListener {
    private val handler = Handler(Looper.getMainLooper())
    private lateinit var sensors: SensorManager
    private lateinit var locations: LocationManager
    private lateinit var wakeLock: PowerManager.WakeLock
    private lateinit var files: TrackWorker
    private lateinit var machine: MotionMachine
    private lateinit var stepDays: StepDays
    private lateinit var heart: HeartSensor

    private var stepCounter: Sensor? = null
    private var pressure: Sensor? = null
    private var significantMotion: Sensor? = null

    private var clockOffsetMs = 0L
    private var lastStepTotal = -1L
    private var lastStepEventMs = 0L
    private var lastPressureMs = 0L
    private var lastFlushMs = 0L
    private var lastHeartMs = 0L
    private var sensorsOn = false
    private val located = mutableSetOf<String>()
    private var savingSteps = false
    private var foregroundTypes = -1

    /** Čo prišlo skôr, než sa z disku obnovil nedokončený záznam. Potom `null`. */
    private var waiting: MutableList<() -> Unit>? = mutableListOf()

    /** Čas, ktorý sa počas záznamu nevráti ani pri zmene hodín v telefóne. */
    private fun now() = SystemClock.elapsedRealtime() + clockOffsetMs

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        sensors = getSystemService(SensorManager::class.java)
        locations = getSystemService(LocationManager::class.java)
        wakeLock = getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "befitting:tracking")
            .apply { setReferenceCounted(false) }
        if (Tracking.granted(this, Tracking.ACTIVITY)) {
            // Krokomer, ktorý telefón sám budí, je len záloha za senzor výrazného pohybu.
            significantMotion = sensors.getDefaultSensor(Sensor.TYPE_SIGNIFICANT_MOTION)
            stepCounter = (if (significantMotion == null) sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER, true) else null)
                ?: sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        }
        pressure = sensors.getDefaultSensor(Sensor.TYPE_PRESSURE)
        clockOffsetMs = System.currentTimeMillis() - SystemClock.elapsedRealtime()
        files = Tracking.files(this)
        stepDays = Tracking.stepDays(this)
        heart = HeartSensor.of(this)
        heart.onBeat = ::addHeart
        val debuggable = applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0
        machine = MotionMachine(hasSteps = stepCounter != null || debuggable)
        Diag.log(this, "service_create", Diag.lastExit(this))
        goForeground()
        wakeLock.acquire(MAX_WAKE_MS)
        files.resume(::restored)
    }

    private fun restored(open: Snapshot?) {
        if (instance !== this) return // Službu medzitým systém ukončil.
        stepCounter?.let { sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_NORMAL, 0, handler) }
        open?.let { handle(machine.restore(it, now())) } ?: syncHardware()
        val jobs = waiting.orEmpty()
        waiting = null
        jobs.forEach { it() }
    }

    private fun whenReady(job: () -> Unit) {
        val w = waiting
        if (w == null) job() else w.add(job)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        foregroundTypes = -1 // Po každom startForegroundService() treba znova zavolať startForeground().
        goForeground()
        val action = intent?.action
        Diag.log(this, "service_start", action ?: "restart")
        val sport = Sport.of(intent?.getStringExtra(EXTRA_SPORT))
        whenReady { act(action, sport) }
        return START_STICKY
    }

    private fun act(action: String?, sport: Sport) {
        when (action) {
            ACTION_WALKING -> handle(machine.onWalkingHint(now()))
            ACTION_VEHICLE -> handle(machine.onVehicleHint(now()))
            ACTION_MANUAL_START -> handle(machine.onManualStart(now(), sport))
            ACTION_MANUAL_STOP -> handle(machine.onManualStop(now()))
            else -> syncHardware()
        }
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        files.flushNow()
        stepDays.save(this)
        sensors.unregisterListener(this)
        significantMotion?.let { sensors.cancelTriggerSensor(motionTrigger, it) }
        locations.removeUpdates(this)
        heart.onBeat = null
        heart.release(HEART_USER)
        if (wakeLock.isHeld) wakeLock.release()
        Diag.log(this, "service_destroy", machine.state.name)
        instance = null
        super.onDestroy()
    }

    private fun handle(effects: List<Effect>) {
        for (e in effects) {
            files.apply(e)
            when (e) {
                is Effect.StateChanged -> Diag.log(this, "state", "${e.state} ${e.reason}")
                is Effect.TrackEnd -> Diag.log(this, "track_end", "${e.kind} ${e.reason}")
                else -> Unit
            }
        }
        if (effects.any { it is Effect.StateChanged }) syncHardware()
    }

    /** Zosúladí GPS, barometer, budenie a upozornenie so stavom automatu. */
    private fun syncHardware() {
        goForeground()
        if (machine.sensorsWanted && !sensorsOn) {
            sensorsOn = true
            startGps()
            pressure?.let { sensors.registerListener(this, it, PRESSURE_PERIOD_US, 0, handler) }
        } else if (!machine.sensorsWanted && sensorsOn) {
            sensorsOn = false
            locations.removeUpdates(this)
            pressure?.let { sensors.unregisterListener(this, it) }
        }
        if (machine.state == State.RECORDING || machine.state == State.PAUSED) heart.use(HEART_USER) else heart.release(HEART_USER)
        handler.removeCallbacks(tick)
        handler.removeCallbacks(linger)
        if (machine.state == State.IDLE) {
            // Telefón smie zaspať, až keď je ukončená trasa na disku.
            files.whenDone { if (machine.state == State.IDLE && wakeLock.isHeld) wakeLock.release() }
            clockOffsetMs = System.currentTimeMillis() - SystemClock.elapsedRealtime()
            armMotionTrigger()
            if (!Tracking.isEnabled(this)) handler.postDelayed(linger, LINGER_MS)
        } else {
            // Aj v pauze: trvá najviac 5 min a bez budenia by sa záznam neuzavrel načas.
            wakeLock.acquire(MAX_WAKE_MS)
            handler.postDelayed(tick, TICK_MS)
        }
    }

    private val tick = object : Runnable {
        override fun run() {
            handle(machine.onTick(now()))
            if (now() - lastFlushMs >= FLUSH_MS) {
                lastFlushMs = now()
                files.flush()
            }
            handler.removeCallbacks(this)
            if (machine.state != State.IDLE) {
                wakeLock.acquire(MAX_WAKE_MS)
                handler.postDelayed(this, TICK_MS)
            }
        }
    }

    /** Bez automatiky službu spustilo len tlačidlo „Idem von“, po skončení ju netreba. */
    private val linger = Runnable { stopSelf() }

    private fun startGps() {
        if (!Tracking.granted(this, Tracking.LOCATION)) {
            Diag.log(this, "gps_error", "no_permission")
            return
        }
        located.clear()
        for ((provider, period) in listOf(LocationManager.GPS_PROVIDER to GPS_PERIOD_MS, LocationManager.NETWORK_PROVIDER to ROUGH_PERIOD_MS)) {
            try {
                locations.requestLocationUpdates(provider, period, 0f, this, Looper.getMainLooper())
            } catch (e: RuntimeException) { // SecurityException alebo telefón bez tohto zdroja polohy
                Diag.log(this, "gps_error", "$provider $e")
            }
        }
    }

    private fun armMotionTrigger() {
        val s = significantMotion ?: return
        sensors.cancelTriggerSensor(motionTrigger, s)
        sensors.requestTriggerSensor(motionTrigger, s)
    }

    /** Telefón sa pohol: na chvíľu ostane hore, aby krokomer stihol povedať, či ide o chôdzu. */
    private val motionTrigger = object : TriggerEventListener() {
        override fun onTrigger(event: TriggerEvent?) {
            if (machine.state != State.IDLE) return
            // O chvíľu dlhšie než kontrola: keby telefón zaspal skôr, snímač by sa už nenastražil.
            wakeLock.acquire(MOTION_CHECK_MS + 5_000)
            handler.postDelayed({ if (machine.state == State.IDLE) armMotionTrigger() }, MOTION_CHECK_MS)
        }
    }

    override fun onSensorChanged(event: SensorEvent) {
        when (event.sensor.type) {
            Sensor.TYPE_STEP_COUNTER -> {
                val total = event.values[0].toLong()
                val now = now()
                val fresh = if (lastStepTotal in 0..total) (total - lastStepTotal).toInt() else 0
                val stepped = minOf(event.timestamp / 1_000_000 + clockOffsetMs, now)
                val gap = stepped - lastStepEventMs
                lastStepTotal = total
                lastStepEventMs = stepped
                stepDays.add(total, stepped)
                if (!savingSteps) savingSteps = handler.postDelayed(saveSteps, FLUSH_MS)
                if (fresh == 0) return
                // V pokoji platí skutočný čas kroku, chôdza sa tak začne tam, kde naozaj začala.
                if (machine.state == State.IDLE) addSteps(stepped, recentSteps(fresh, gap, now - stepped)) else addSteps(now, fresh)
            }
            Sensor.TYPE_PRESSURE -> {
                val t = now()
                if (t - lastPressureMs < 950) return
                lastPressureMs = t
                handle(machine.onPressure(t, event.values[0]))
            }
        }
    }

    private val saveSteps = Runnable {
        savingSteps = false
        stepDays.save(this)
    }

    private fun addSteps(t: Long, count: Int) {
        if (count > 0) handle(machine.onSteps(t, count))
    }

    private fun addHeart(bpm: Int) {
        val t = now()
        if (t - lastHeartMs < HEART_PERIOD_MS) return
        lastHeartMs = t
        handle(machine.onHeart(t, bpm))
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    override fun onLocationChanged(l: Location) {
        if (!l.hasAccuracy()) return
        val source = l.provider ?: LocationManager.GPS_PROVIDER
        // Do denníka len zdroj a presnosť, nie samotná poloha.
        if (located.add(source)) Diag.log(this, "first_fix", "$source ${l.accuracy.toInt()} m")
        val fix = Fix(
            timeMs = l.elapsedRealtimeNanos / 1_000_000 + clockOffsetMs,
            lat = l.latitude,
            lon = l.longitude,
            accuracyM = l.accuracy,
            altitudeM = if (l.hasAltitude()) l.altitude else null,
            speedMps = if (l.hasSpeed()) l.speed else null,
        )
        handle(if (source == LocationManager.NETWORK_PROVIDER) machine.onRoughFix(fix) else machine.onFix(fix))
    }

    override fun onProviderDisabled(provider: String) = Diag.log(this, "gps_disabled", provider)
    override fun onProviderEnabled(provider: String) = Diag.log(this, "gps_enabled", provider)

    @Deprecated("Volá ju len Android 9 a starší")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) = Unit

    private fun goForeground() {
        val types = wantedTypes()
        try {
            if (types != foregroundTypes) {
                if (Build.VERSION.SDK_INT >= 29 && types != 0) {
                    startForeground(NOTIFICATION_ID, notification(), types)
                } else {
                    startForeground(NOTIFICATION_ID, notification())
                }
                foregroundTypes = types
            } else {
                getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, notification())
            }
            lastError = null
        } catch (e: RuntimeException) {
            // Najčastejšie: záznam z pozadia bez povolenia polohy „vždy“.
            lastError = e.toString()
            Diag.log(this, "foreground_error", e.toString())
        }
    }

    private fun wantedTypes(): Int {
        if (Build.VERSION.SDK_INT < 29) return 0
        var types = 0
        val recording = machineReady && machine.state != State.IDLE
        if (Tracking.granted(this, Tracking.LOCATION) && (recording || Build.VERSION.SDK_INT < 34)) {
            types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
        }
        if (Build.VERSION.SDK_INT >= 34 && Tracking.granted(this, Tracking.ACTIVITY)) {
            types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH
        }
        if (types == 0 && Tracking.granted(this, Tracking.LOCATION)) types = ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
        return types
    }

    private val machineReady get() = ::machine.isInitialized

    private fun notification(): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, text(R.string.channel_tracking), NotificationManager.IMPORTANCE_LOW),
        )
        val state = if (machineReady) machine.state else State.IDLE
        val title = when (state) {
            State.IDLE -> R.string.state_idle
            State.CANDIDATE -> R.string.state_candidate
            State.RECORDING -> R.string.state_recording
            State.PAUSED -> R.string.state_paused
        }
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val manual = if (state == State.IDLE || state == State.CANDIDATE) ACTION_MANUAL_START else ACTION_MANUAL_STOP
        val label = if (manual == ACTION_MANUAL_START) R.string.action_go_out else R.string.action_stop
        val button = PendingIntent.getForegroundService(this, 1, intent(this, manual), PendingIntent.FLAG_IMMUTABLE)
        return Notification.Builder(this, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setContentTitle(text(title))
            .setContentIntent(open)
            .setOngoing(true)
            .addAction(Notification.Action.Builder(null, text(label), button).build())
            .build()
    }

    /** Len pre ladiacu zostavu: emulátor nemá krokomer. */
    fun debugSteps(count: Int) = whenReady { addSteps(now(), count) }

    val state get() = machine.state

    companion object {
        const val ACTION_WATCH = "befitting.WATCH"
        const val ACTION_WALKING = "befitting.WALKING"
        const val ACTION_VEHICLE = "befitting.VEHICLE"
        const val ACTION_MANUAL_START = "befitting.MANUAL_START"
        const val ACTION_MANUAL_STOP = "befitting.MANUAL_STOP"
        const val EXTRA_SPORT = "sport"

        private const val CHANNEL = "tracking"
        private const val NOTIFICATION_ID = 1
        private const val TICK_MS = 5_000L
        private const val FLUSH_MS = 15_000L
        private const val GPS_PERIOD_MS = 5_000L
        private const val ROUGH_PERIOD_MS = 30_000L
        private const val PRESSURE_PERIOD_US = 1_000_000
        private const val HEART_PERIOD_MS = 4_500L // Snímač hlási tep každú sekundu, do súboru stačí každých 5.
        private const val HEART_USER = "tracking"
        private const val LINGER_MS = 5 * 60_000L
        private const val MOTION_CHECK_MS = 60_000L
        private const val MAX_WAKE_MS = 60_000L

        var instance: TrackingService? = null
            private set
        var lastError: String? = null
            private set

        fun intent(context: Context, action: String): Intent =
            Intent(context, TrackingService::class.java).setAction(action)

        /**
         * Kým telefón spal, krokomer kroky sčítal a po zobudení ich ohlási naraz.
         * Vráti, koľko z nich zhruba pripadá na posledných 30 sekúnd pred krokom; staré kroky neráta.
         */
        fun recentSteps(count: Int, gapMs: Long, ageMs: Long): Int = when {
            ageMs > 60_000 -> 0
            gapMs <= 30_000 -> count
            else -> (count * 30_000L / gapMs).toInt()
        }
    }
}
