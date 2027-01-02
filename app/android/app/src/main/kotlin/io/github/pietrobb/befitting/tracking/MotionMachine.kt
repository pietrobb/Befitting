package io.github.pietrobb.befitting.tracking

import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

enum class State { IDLE, CANDIDATE, RECORDING, PAUSED }

/**
 * ASK: trasa spustená tlačidlom „Idem von“ neopustila okolie začiatku, rozhodne používateľ (P12).
 * UNPLACED: chýbala poloha z GPS, takže nemožno tvrdiť, že sa chodilo doma, ani ukázať trasu.
 */
enum class TrackKind { WALK, INDOOR, ASK, UNPLACED }

/**
 * Čím sa používateľ pohybuje. Všetko okrem chôdze sa vyberá ručne a pohyb sa pozná z GPS, nie z krokov.
 * Nad [maxMps] v minútovom priemere ide o auto.
 */
enum class Sport(val maxMps: Double) {
    WALK(2.5), BIKE(20.0), SCOOTER(12.0), SKATES(12.0), OTHER(12.0);

    val bySteps get() = this == WALK

    companion object {
        fun of(name: String?) = entries.firstOrNull { it.name == name } ?: WALK
    }
}

data class Fix(
    val timeMs: Long,
    val lat: Double,
    val lon: Double,
    val accuracyM: Float,
    val altitudeM: Double?,
    val speedMps: Float?,
)

/** Stav rozbehnutého záznamu prečítaný zo súboru po páde alebo reštarte. */
data class Snapshot(
    val startMs: Long,
    val manual: Boolean,
    val home: HomeRadius,
    val lastMotionMs: Long,
    val sport: Sport = Sport.WALK,
)

sealed interface Effect {
    data class StateChanged(val timeMs: Long, val state: State, val reason: String) : Effect
    data class TrackBegin(val startMs: Long, val manual: Boolean, val sport: Sport = Sport.WALK) : Effect
    data class TrackPoint(val fix: Fix) : Effect
    /** Približná poloha z Wi-Fi a mobilných sietí. Nepatrí do trasy ani do kilometrov. */
    data class TrackRough(val fix: Fix) : Effect
    data class TrackPressure(val timeMs: Long, val hPa: Float) : Effect
    data class TrackSteps(val timeMs: Long, val count: Int) : Effect
    data class TrackHeart(val timeMs: Long, val bpm: Int) : Effect
    data class TrackEnd(val endMs: Long, val kind: TrackKind, val reason: String) : Effect
}

fun distanceM(aLat: Double, aLon: Double, bLat: Double, bLon: Double): Double {
    val dLat = Math.toRadians(bLat - aLat)
    val dLon = Math.toRadians(bLon - aLon)
    val h = sin(dLat / 2).let { it * it } +
        cos(Math.toRadians(aLat)) * cos(Math.toRadians(bLat)) * sin(dLon / 2).let { it * it }
    return 2 * 6_371_000.0 * asin(sqrt(h.coerceAtMost(1.0)))
}

private fun Fix.distanceTo(o: Fix) = distanceM(lat, lon, o.lat, o.lon)

/**
 * Sleduje, či sa používateľ vzdialil od začiatku (P12). Tri body po sebe odfiltrujú skok GPS v budove.
 *
 * Začiatok určí prvá poloha, aj približná z Wi-Fi: tá býva k dispozícii skôr než GPS. Opustenie domu
 * však potvrdí len GPS, približná poloha po čase bez GPS prezradí iba to, že doma sa nechodilo.
 */
class HomeRadius {
    var start: Fix? = null
        private set
    var leftMs: Long? = null
        private set
    var roughLeftMs: Long? = null
        private set
    var firstGpsMs: Long? = null
        private set

    private var roughStart = false
    private var lastGpsMs: Long? = null
    private var beyond = 0
    private var roughBeyond = 0

    fun add(fix: Fix) {
        if (fix.accuracyM > MotionMachine.MAX_ACCURACY_M) return
        val known = start
        if (known == null || roughStart && firstGpsMs == null && !reachable(known, fix)) {
            start = fix
            roughStart = false
        }
        if (firstGpsMs == null) firstGpsMs = fix.timeMs
        lastGpsMs = fix.timeMs
        roughBeyond = 0
        beyond = if (isBeyond(fix, 0f)) beyond + 1 else 0
        if (beyond >= 3 && leftMs == null) leftMs = fix.timeMs
    }

    fun addRough(fix: Fix) {
        if (fix.accuracyM > MAX_ROUGH_M) return
        if (start == null) {
            start = fix
            roughStart = true
        }
        if (lastGpsMs?.let { fix.timeMs - it < GPS_FRESH_MS } == true) return
        roughBeyond = if (isBeyond(fix, fix.accuracyM)) roughBeyond + 1 else 0
        if (roughBeyond >= 3 && roughLeftMs == null) roughLeftMs = fix.timeMs
    }

    private fun isBeyond(fix: Fix, slackM: Float): Boolean {
        val s = start ?: return false
        return s.distanceTo(fix) >= RADIUS_M + slackM + if (roughStart) s.accuracyM else 0f
    }

    /** Presťahovaný router sa hlási zo starej adresy. Kam by sa pešo nedalo dôjsť, tam začiatok nebol. */
    private fun reachable(from: Fix, to: Fix) =
        from.distanceTo(to) <= RADIUS_M + from.accuracyM + to.accuracyM + (to.timeMs - from.timeMs) / 1000.0 * MAX_ON_FOOT_MPS

    companion object {
        const val RADIUS_M = 50.0
        const val MAX_ROUGH_M = 60f
        private const val GPS_FRESH_MS = 60_000L
        private const val MAX_ON_FOOT_MPS = 5.0
    }
}

/**
 * Stavy sledovania pohybu zo špecifikácie, bez závislosti na Androide.
 *
 * Za pohyb sa považujú kroky, nie zmena polohy. Preto jazda ani skákanie GPS záznam nepredĺžia.
 * Výnimkou je ručne zvolený [Sport] bez krokov, napríklad bicykel: tam rozhoduje posun podľa GPS.
 * Časy sú v milisekundách a nesmú sa vracať; volať z jedného vlákna.
 */
class MotionMachine(private val hasSteps: Boolean = true) {
    var state = State.IDLE
        private set

    /** GPS a barometer majú bežať. Bez krokov by sa pokračovanie po pauze inak než z GPS nezistilo. */
    val sensorsWanted get() = state == State.CANDIDATE || state == State.RECORDING || state == State.PAUSED && !sport.bySteps

    private data class StepBatch(val timeMs: Long, val count: Int)

    private val stepWindow = ArrayDeque<StepBatch>()
    private val fixWindow = ArrayDeque<Fix>()
    private val pending = mutableListOf<Effect>()
    private var home = HomeRadius()
    private var startMs = 0L
    private var manual = false
    private var sport = Sport.WALK
    private var lastMotionMs = 0L
    private var candidateSteps = 0
    private var vehicleHits = 0
    private var rollingHits = 0
    private var ignoreStepsUntilMs = 0L

    fun onWalkingHint(t: Long): List<Effect> =
        if (state == State.IDLE) enterCandidate(t, "system") else emptyList()

    fun onVehicleHint(t: Long): List<Effect> =
        if (state == State.IDLE || !sport.bySteps || walkingNow(t)) emptyList() else leaveByVehicle(t)

    fun onManualStart(t: Long, with: Sport = Sport.WALK): List<Effect> {
        if (state == State.RECORDING || state == State.PAUSED) return emptyList()
        if (state == State.IDLE || !with.bySteps) reset(t)
        manual = true
        sport = with
        lastMotionMs = t
        return beginRecording(t, "user")
    }

    fun onManualStop(t: Long): List<Effect> = when (state) {
        State.IDLE -> emptyList()
        State.CANDIDATE -> goIdle(t, "user")
        State.RECORDING -> finish(t, t, "user")
        State.PAUSED -> finish(t, lastMotionMs, "user")
    }

    fun onSteps(t: Long, count: Int): List<Effect> {
        stepWindow.addLast(StepBatch(t, count))
        while (stepWindow.first().timeMs < t - WINDOW_MS) stepWindow.removeFirst()
        if (walkingNow(t)) lastMotionMs = t
        val steps = Effect.TrackSteps(t, count)
        return when (state) {
            State.IDLE ->
                if (t >= ignoreStepsUntilMs && stepsSince(t - 30_000) >= 20) enterCandidate(t, "steps") else emptyList()
            State.CANDIDATE -> {
                candidateSteps += count
                pending += steps
                confirmCandidate(t)
            }
            State.RECORDING -> listOf(steps)
            State.PAUSED ->
                if (walkingNow(t)) {
                    fixWindow.clear()
                    listOf(steps) + changeState(t, State.RECORDING, "steps")
                } else {
                    listOf(steps)
                }
        }
    }

    fun onFix(fix: Fix): List<Effect> {
        if (!sensorsWanted) return emptyList()
        val t = fix.timeMs
        val point = Effect.TrackPoint(fix)
        if (state == State.CANDIDATE) pending += point
        val out = if (state == State.CANDIDATE) emptyList() else listOf(point)
        if (fix.accuracyM > MAX_ACCURACY_M) return out
        home.add(fix)
        fixWindow.addLast(fix)
        while (fixWindow.first().timeMs < t - WINDOW_MS) fixWindow.removeFirst()
        vehicleHits = if (looksLikeVehicle()) vehicleHits + 1 else 0
        if (vehicleHits >= 3) return out + leaveByVehicle(t)
        if (!sport.bySteps) return out + roll(t)
        return out + confirmCandidate(t)
    }

    fun onRoughFix(fix: Fix): List<Effect> {
        // Systém môže najprv vrátiť staršiu zapamätanú polohu, ešte spred cesty autom.
        if (!sensorsWanted || fix.timeMs < startMs - WINDOW_MS) return emptyList()
        home.addRough(fix)
        val rough = Effect.TrackRough(fix)
        if (state != State.CANDIDATE) return listOf(rough)
        pending += rough
        return emptyList()
    }

    fun onPressure(t: Long, hPa: Float): List<Effect> {
        val p = Effect.TrackPressure(t, hPa)
        return when (state) {
            State.CANDIDATE -> { pending += p; emptyList() }
            State.RECORDING -> listOf(p)
            State.PAUSED -> if (sport.bySteps) emptyList() else listOf(p)
            State.IDLE -> emptyList()
        }
    }

    /** Tep patrí k záznamu aj počas pauzy, stav nemení. */
    fun onHeart(t: Long, bpm: Int): List<Effect> =
        if (state == State.RECORDING || state == State.PAUSED) listOf(Effect.TrackHeart(t, bpm)) else emptyList()

    fun onTick(t: Long): List<Effect> {
        if (state == State.CANDIDATE) {
            val lastStep = maxOf(startMs, stepWindow.lastOrNull()?.timeMs ?: 0)
            return if (t - lastStep >= FALSE_ALARM_MS) goIdle(t, "false_alarm") else confirmCandidate(t)
        }
        if (!hasSteps && sport.bySteps || state == State.IDLE) return emptyList()
        val quiet = t - lastMotionMs
        return when {
            quiet >= END_MS -> finish(t, lastMotionMs, "still")
            quiet >= PAUSE_MS && state == State.RECORDING -> changeState(t, State.PAUSED, "still")
            else -> emptyList()
        }
    }

    fun restore(s: Snapshot, now: Long): List<Effect> {
        reset(s.startMs)
        manual = s.manual
        sport = s.sport
        home = s.home
        lastMotionMs = s.lastMotionMs
        state = State.RECORDING
        return if (now - lastMotionMs >= END_MS) {
            finish(now, lastMotionMs, "interrupted")
        } else {
            changeState(now, State.RECORDING, "restored")
        }
    }

    private fun stepsSince(t: Long) = stepWindow.sumOf { if (it.timeMs > t) it.count else 0 }

    private fun walkingNow(t: Long) = stepsSince(t - 30_000) >= 10

    private fun reset(t: Long) {
        startMs = t
        lastMotionMs = t
        manual = false
        sport = Sport.WALK
        candidateSteps = 0
        vehicleHits = 0
        rollingHits = 0
        pending.clear()
        fixWindow.clear()
        home = HomeRadius()
    }

    private fun enterCandidate(t: Long, reason: String): List<Effect> {
        reset(t)
        return changeState(t, State.CANDIDATE, reason)
    }

    private fun confirmCandidate(t: Long): List<Effect> {
        if (state != State.CANDIDATE || candidateSteps < MIN_CANDIDATE_STEPS) return emptyList()
        val s = home.start
        val last = fixWindow.lastOrNull()
        val farEnough = s != null && last != null && s.distanceTo(last).let { it >= 100 && candidateSteps >= it * MIN_STEPS_PER_M }
        // Kto po minúte chôdze zastal, tomu sa záznam nesmie začať až postojačky.
        val longEnough = t - startMs >= CONFIRM_MS && walkingNow(t)
        return if (longEnough || farEnough) beginRecording(t, "confirmed") else emptyList()
    }

    private fun beginRecording(t: Long, reason: String): List<Effect> {
        val out = listOf(Effect.TrackBegin(startMs, manual, sport)) + pending + changeState(t, State.RECORDING, reason)
        pending.clear()
        return out
    }

    /** Posun za poslednú minútu predĺži záznam bez krokov. Tri body po sebe odfiltrujú skok GPS. */
    private fun roll(t: Long): List<Effect> {
        rollingHits = if (fixWindow.first().distanceTo(fixWindow.last()) >= MIN_ROLL_M) rollingHits + 1 else 0
        if (rollingHits < 3) return emptyList()
        lastMotionMs = t
        return if (state == State.PAUSED) changeState(t, State.RECORDING, "moving") else emptyList()
    }

    /**
     * Presun s príliš málo krokmi na meter za poslednú minútu. Chôdza má asi 1,3 kroku na meter, beh 0,5 až 1,
     * auto nulu. Rýchla jazda sa pozná zo vzdušnej vzdialenosti, pomalá tam a späť podľa [rolling].
     */
    private fun looksLikeVehicle(): Boolean {
        if (!hasSteps && sport.bySteps) return false
        val a = fixWindow.first()
        val b = fixWindow.last()
        val sec = (b.timeMs - a.timeMs) / 1000.0
        if (sec < 30) return false
        val d = a.distanceTo(b)
        if (!sport.bySteps) return d / sec > sport.maxMps
        val steps = stepsSince(a.timeMs)
        return d / sec > sport.maxMps && steps < d * MIN_STEPS_PER_M || sec >= 45 && rolling(sec, steps)
    }

    /**
     * Pomalá jazda, napríklad pluhovanie na štvorkolke, kde otrasy vyrábajú kroky. Rovnaké pravidlo má driven.dart.
     * Z dĺžky cesty a rýchlosti z GPS platí menšia, lebo skákanie polohy metre pridáva.
     */
    private fun rolling(sec: Double, steps: Int): Boolean {
        var path = 0.0
        var measured = 0.0
        for ((a, b) in fixWindow.zipWithNext()) {
            val m = a.distanceTo(b)
            if (m > (b.timeMs - a.timeMs) / 1000.0 * MAX_ROLL_MPS) continue // skok GPS
            path += m
            measured += if (a.speedMps == null || b.speedMps == null) m
            else (a.speedMps + b.speedMps) / 2.0 * (b.timeMs - a.timeMs) / 1000
        }
        val m = minOf(path, measured)
        return m >= sec * MIN_ROLL_MPS && steps < m * MIN_WALK_STEPS_PER_M && steps < sec * RUN_STEPS_PER_S
    }

    private fun leaveByVehicle(t: Long): List<Effect> {
        ignoreStepsUntilMs = t + 60_000
        if (state == State.CANDIDATE) return goIdle(t, "vehicle")
        // Ak telefón hlási kroky aj počas jazdy (bicykel), koniec je na začiatku posúdenej minúty.
        val stillStepping = t - lastMotionMs < 15_000
        val end = if (stillStepping) fixWindow.firstOrNull()?.timeMs ?: t else lastMotionMs
        return finish(t, maxOf(end, startMs), "vehicle")
    }

    private fun finish(t: Long, endMs: Long, reason: String): List<Effect> {
        // Poloha, ktorá prišla až po dochodení, o chôdzi nič nehovorí.
        fun before(ms: Long?) = ms != null && ms <= endMs
        val kind = when {
            before(home.leftMs) -> TrackKind.WALK
            manual && before(home.firstGpsMs) -> TrackKind.ASK
            manual || !before(home.start?.timeMs) || before(home.roughLeftMs) -> TrackKind.UNPLACED
            else -> TrackKind.INDOOR
        }
        return listOf(Effect.TrackEnd(endMs, kind, reason)) + goIdle(t, reason)
    }

    private fun goIdle(t: Long, reason: String): List<Effect> {
        pending.clear()
        fixWindow.clear()
        stepWindow.clear()
        return changeState(t, State.IDLE, reason)
    }

    private fun changeState(t: Long, s: State, reason: String): List<Effect> {
        state = s
        return listOf(Effect.StateChanged(t, s, reason))
    }

    companion object {
        const val MAX_ACCURACY_M = 30f
        const val PAUSE_MS = 5 * 60_000L
        const val END_MS = 10 * 60_000L
        const val MIN_ROLL_M = 50.0
        private const val CONFIRM_MS = 2 * 60_000L
        private const val FALSE_ALARM_MS = 60_000L
        private const val WINDOW_MS = 60_000L
        private const val MIN_CANDIDATE_STEPS = 60
        private const val MIN_STEPS_PER_M = 0.35
        private const val MIN_ROLL_MPS = 1.5
        private const val MAX_ROLL_MPS = 10.0
        private const val MIN_WALK_STEPS_PER_M = 0.55
        private const val RUN_STEPS_PER_S = 2
    }
}
