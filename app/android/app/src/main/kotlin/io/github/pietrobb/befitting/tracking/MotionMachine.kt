package io.github.pietrobb.befitting.tracking

import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

enum class State { IDLE, CANDIDATE, RECORDING, PAUSED }

/** ASK: trasa spustená tlačidlom „Idem von“ neopustila okolie začiatku, rozhodne používateľ (P12). */
enum class TrackKind { WALK, INDOOR, ASK }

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
    val start: Fix?,
    val leftHomeMs: Long?,
    val lastMotionMs: Long,
)

sealed interface Effect {
    data class StateChanged(val timeMs: Long, val state: State, val reason: String) : Effect
    data class TrackBegin(val startMs: Long, val manual: Boolean) : Effect
    data class TrackPoint(val fix: Fix) : Effect
    data class TrackPressure(val timeMs: Long, val hPa: Float) : Effect
    data class TrackSteps(val timeMs: Long, val count: Int) : Effect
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

/** Sleduje, či sa používateľ vzdialil od začiatku (P12). Tri body po sebe odfiltrujú skok GPS v budove. */
class HomeRadius(var start: Fix? = null, var leftMs: Long? = null) {
    private var beyond = 0

    fun add(fix: Fix) {
        if (fix.accuracyM > MotionMachine.MAX_ACCURACY_M) return
        val s = start ?: fix.also { start = it }
        beyond = if (s.distanceTo(fix) >= RADIUS_M) beyond + 1 else 0
        if (beyond >= 3 && leftMs == null) leftMs = fix.timeMs
    }

    companion object {
        const val RADIUS_M = 50.0
    }
}

/**
 * Stavy sledovania pohybu zo špecifikácie, bez závislosti na Androide.
 *
 * Za pohyb sa považujú kroky, nie zmena polohy. Preto jazda ani skákanie GPS záznam nepredĺžia.
 * Časy sú v milisekundách a nesmú sa vracať; volať z jedného vlákna.
 */
class MotionMachine(private val hasSteps: Boolean = true) {
    var state = State.IDLE
        private set

    /** GPS a barometer majú bežať. */
    val sensorsWanted get() = state == State.CANDIDATE || state == State.RECORDING

    private data class StepBatch(val timeMs: Long, val count: Int)

    private val stepWindow = ArrayDeque<StepBatch>()
    private val fixWindow = ArrayDeque<Fix>()
    private val pending = mutableListOf<Effect>()
    private var home = HomeRadius()
    private var startMs = 0L
    private var manual = false
    private var lastMotionMs = 0L
    private var candidateSteps = 0
    private var vehicleHits = 0
    private var ignoreStepsUntilMs = 0L

    fun onWalkingHint(t: Long): List<Effect> =
        if (state == State.IDLE) enterCandidate(t, "system") else emptyList()

    fun onVehicleHint(t: Long): List<Effect> =
        if (state == State.IDLE || walkingNow(t)) emptyList() else leaveByVehicle(t)

    fun onManualStart(t: Long): List<Effect> {
        if (state == State.RECORDING || state == State.PAUSED) return emptyList()
        if (state == State.IDLE) reset(t)
        manual = true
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
        val out = if (state == State.RECORDING) listOf(point) else emptyList()
        if (fix.accuracyM > MAX_ACCURACY_M) return out
        home.add(fix)
        fixWindow.addLast(fix)
        while (fixWindow.first().timeMs < t - WINDOW_MS) fixWindow.removeFirst()
        vehicleHits = if (looksLikeVehicle()) vehicleHits + 1 else 0
        if (vehicleHits >= 3) return out + leaveByVehicle(t)
        return out + confirmCandidate(t)
    }

    fun onPressure(t: Long, hPa: Float): List<Effect> {
        val p = Effect.TrackPressure(t, hPa)
        return when (state) {
            State.CANDIDATE -> { pending += p; emptyList() }
            State.RECORDING -> listOf(p)
            else -> emptyList()
        }
    }

    fun onTick(t: Long): List<Effect> {
        if (state == State.CANDIDATE) {
            val lastStep = maxOf(startMs, stepWindow.lastOrNull()?.timeMs ?: 0)
            return if (t - lastStep >= FALSE_ALARM_MS) goIdle(t, "false_alarm") else confirmCandidate(t)
        }
        if (!hasSteps || state == State.IDLE) return emptyList()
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
        home = HomeRadius(s.start, s.leftHomeMs)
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
        candidateSteps = 0
        vehicleHits = 0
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
        return if (t - startMs >= CONFIRM_MS || farEnough) beginRecording(t, "confirmed") else emptyList()
    }

    private fun beginRecording(t: Long, reason: String): List<Effect> {
        val out = listOf(Effect.TrackBegin(startMs, manual)) + pending + changeState(t, State.RECORDING, reason)
        pending.clear()
        return out
    }

    /**
     * Rýchly presun s príliš málo krokmi na meter. Chôdza má asi 1,3 kroku na meter, beh 0,5 až 1,
     * auto nulu. Berie sa vzdušná vzdialenosť za poslednú minútu.
     */
    private fun looksLikeVehicle(): Boolean {
        if (!hasSteps) return false
        val a = fixWindow.first()
        val b = fixWindow.last()
        val sec = (b.timeMs - a.timeMs) / 1000.0
        if (sec < 30) return false
        val d = a.distanceTo(b)
        return d / sec > 2.5 && stepsSince(a.timeMs) < d * MIN_STEPS_PER_M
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
        val left = home.leftMs
        val kind = when {
            left != null && left <= endMs -> TrackKind.WALK
            manual -> TrackKind.ASK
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
        private const val CONFIRM_MS = 2 * 60_000L
        private const val FALSE_ALARM_MS = 60_000L
        private const val WINDOW_MS = 60_000L
        private const val MIN_CANDIDATE_STEPS = 60
        private const val MIN_STEPS_PER_M = 0.35
    }
}
