package io.github.pietrobb.befitting

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.PermissionController
import androidx.health.connect.client.aggregate.AggregateMetric
import androidx.health.connect.client.aggregate.AggregationResult
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.HeartRateRecord
import androidx.health.connect.client.records.RestingHeartRateRecord
import androidx.health.connect.client.records.SleepSessionRecord
import androidx.health.connect.client.records.StepsRecord
import androidx.health.connect.client.records.WeightRecord
import androidx.health.connect.client.request.AggregateGroupByPeriodRequest
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.Period
import java.time.ZoneId
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/** Deň údajov so začiatkom posunutým oproti polnoci o [startHour] hodín. */
class ShiftedDay(private val startHour: Long) {
    fun start(day: LocalDate): LocalDateTime = day.atStartOfDay().plusHours(startHour)
    fun of(start: LocalDateTime): LocalDate = start.minusHours(startHour).toLocalDate()

    companion object {
        /** Deň sa končí o 4:00 ako v jadre. */
        val ACTIVE = ShiftedDay(4)

        /** Noc od 18:00 do 18:00 patrí dňu, v ktorom sa človek zobudil. */
        val NIGHT = ShiftedDay(-6)
    }
}

/**
 * Health Connect. Appka z neho len číta, len to, čo používateľ povolil, a len keď je otvorená.
 *
 * Kroky, spánok a tep dáva spočítané samotný Health Connect: ten vie, ktoré záznamy z hodiniek a z telefónu sa
 * prekrývajú, a neráta ich dvakrát.
 */
class Health(private val activity: Activity) {
    private val scope = MainScope()
    private val client by lazy { HealthConnectClient.getOrCreate(activity) }
    private var asking: MethodChannel.Result? = null

    fun call(call: MethodCall, result: MethodChannel.Result): Boolean {
        when (call.method) {
            "healthState" -> answer(result) { state() }
            "healthAsk" -> ask(result)
            "healthRead" -> answer(result) {
                read(LocalDate.parse(call.argument<String>("from")!!), LocalDate.parse(call.argument<String>("to")!!))
            }
            "healthSettings" -> { settings(); result.success(null) }
            else -> return false
        }
        return true
    }

    fun close() = scope.cancel()

    private fun answer(result: MethodChannel.Result, work: suspend () -> Any?) {
        scope.launch {
            try {
                result.success(work())
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) { // Health Connect hlási výpadok aj ako IllegalState, Security, IO a Remote.
                result.error("health", e.toString(), null)
            }
        }
    }

    private suspend fun state(): Map<String, Any> {
        val sdk = HealthConnectClient.getSdkStatus(activity)
        val ready = sdk == HealthConnectClient.SDK_AVAILABLE
        return mapOf(
            "state" to when (sdk) {
                HealthConnectClient.SDK_AVAILABLE -> "ready"
                HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED -> "update"
                else -> "missing"
            },
            "granted" to if (ready) granted().let { all -> TYPES.filterValues { it.any(all::contains) }.keys.toList() } else listOf(),
        )
    }

    private suspend fun granted() = client.permissionController.getGrantedPermissions()

    /** Odpovie, až keď používateľ otázku zavrie. Po druhom odmietnutí ju systém už neukáže a odpovie hneď. */
    private fun ask(result: MethodChannel.Result) {
        val wanted = TYPES.values.flatten().toSet()
        asking?.success(null)
        asking = result
        if (Build.VERSION.SDK_INT >= 34) {
            activity.requestPermissions(wanted.toTypedArray(), REQUEST)
        } else {
            val question = PermissionController.createRequestPermissionResultContract().createIntent(activity, wanted)
            try {
                @Suppress("DEPRECATION")
                activity.startActivityForResult(question, REQUEST)
            } catch (e: ActivityNotFoundException) {
                asked()
            }
        }
    }

    fun asked() {
        val result = asking ?: return
        asking = null
        answer(result) { state() }
    }

    /** Povolenia appky. Kde Health Connect chýba, ponúkne ho obchod. */
    private fun settings() {
        val ready = HealthConnectClient.getSdkStatus(activity) == HealthConnectClient.SDK_AVAILABLE
        val places = if (ready) {
            listOfNotNull(
                if (Build.VERSION.SDK_INT >= 34) {
                    Intent("android.health.connect.action.MANAGE_HEALTH_PERMISSIONS")
                        .putExtra(Intent.EXTRA_PACKAGE_NAME, activity.packageName)
                } else {
                    null
                },
                HealthConnectClient.getHealthConnectManageDataIntent(activity),
            )
        } else {
            listOf(
                Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$PROVIDER&url=healthconnect%3A%2F%2Fonboarding")),
                Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$PROVIDER")),
            )
        }
        for (place in places) {
            try {
                return activity.startActivity(place)
            } catch (e: ActivityNotFoundException) {
                continue
            } catch (e: SecurityException) {
                continue
            }
        }
    }

    private suspend fun read(from: LocalDate, to: LocalDate): Map<String, Any> {
        val granted = granted()
        val days = sortedMapOf<LocalDate, MutableMap<String, Any>>()
        fun put(day: LocalDate, name: String, value: Long?) {
            if (value != null) days.getOrPut(day) { mutableMapOf() }[name] = value
        }
        if (STEPS in granted) {
            byDay(ShiftedDay.ACTIVE, from, to, setOf(StepsRecord.COUNT_TOTAL)) { day, r ->
                put(day, "steps", r[StepsRecord.COUNT_TOTAL])
            }
        }
        if (SLEEP in granted) {
            byDay(ShiftedDay.NIGHT, from, to, setOf(SleepSessionRecord.SLEEP_DURATION_TOTAL)) { day, r ->
                put(day, "sleepMin", r[SleepSessionRecord.SLEEP_DURATION_TOTAL]?.toMinutes())
            }
        }
        if (RESTING in granted) {
            byDay(ShiftedDay.ACTIVE, from, to, setOf(RestingHeartRateRecord.BPM_AVG)) { day, r ->
                put(day, "restingBpm", r[RestingHeartRateRecord.BPM_AVG])
            }
        }
        if (HEART in granted) {
            val beats = setOf(HeartRateRecord.BPM_AVG, HeartRateRecord.BPM_MIN, HeartRateRecord.BPM_MAX)
            byDay(ShiftedDay.ACTIVE, from, to, beats) { day, r ->
                put(day, "meanBpm", r[HeartRateRecord.BPM_AVG])
                put(day, "minBpm", r[HeartRateRecord.BPM_MIN])
                put(day, "maxBpm", r[HeartRateRecord.BPM_MAX])
            }
        }
        return mapOf(
            "days" to days.map { (day, values) -> values + ("day" to "$day") },
            "weights" to if (WEIGHT in granted) weights(from, to) else listOf(),
        )
    }

    private suspend fun byDay(
        shift: ShiftedDay,
        from: LocalDate,
        to: LocalDate,
        metrics: Set<AggregateMetric<*>>,
        take: (LocalDate, AggregationResult) -> Unit,
    ) {
        val range = TimeRangeFilter.between(shift.start(from), shift.start(to.plusDays(1)))
        for (r in client.aggregateGroupByPeriod(AggregateGroupByPeriodRequest(metrics, range, Period.ofDays(1)))) {
            take(shift.of(r.startTime), r.result)
        }
    }

    private suspend fun weights(from: LocalDate, to: LocalDate): List<Map<String, Any>> {
        val range = TimeRangeFilter.between(ShiftedDay.ACTIVE.start(from), ShiftedDay.ACTIVE.start(to.plusDays(1)))
        val all = mutableListOf<Map<String, Any>>()
        var page: String? = null
        do {
            val r = client.readRecords(ReadRecordsRequest(WeightRecord::class, range, pageToken = page))
            for (w in r.records) {
                val offset = w.zoneOffset ?: ZoneId.systemDefault().rules.getOffset(w.time)
                all += mapOf(
                    "at" to w.time.toEpochMilli(), "offsetMin" to offset.totalSeconds / 60, "kg" to w.weight.inKilograms,
                )
            }
            page = r.pageToken
        } while (!page.isNullOrEmpty())
        return all
    }

    companion object {
        const val REQUEST = 7305
        private const val PROVIDER = "com.google.android.apps.healthdata"

        private val STEPS = HealthPermission.getReadPermission(StepsRecord::class)
        private val WEIGHT = HealthPermission.getReadPermission(WeightRecord::class)
        private val HEART = HealthPermission.getReadPermission(HeartRateRecord::class)
        private val RESTING = HealthPermission.getReadPermission(RestingHeartRateRecord::class)
        private val SLEEP = HealthPermission.getReadPermission(SleepSessionRecord::class)

        /** Mená pozná aj Dart. */
        private val TYPES = linkedMapOf(
            "steps" to setOf(STEPS), "weight" to setOf(WEIGHT), "heart" to setOf(HEART, RESTING), "sleep" to setOf(SLEEP),
        )
    }
}
