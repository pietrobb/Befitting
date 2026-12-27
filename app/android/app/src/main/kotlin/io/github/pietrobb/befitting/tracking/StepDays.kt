package io.github.pietrobb.befitting.tracking

import android.content.Context
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import kotlin.math.ceil

/**
 * Denný počet krokov z krokomera telefónu (P10).
 *
 * Krokomer hlási súčet od zapnutia telefónu. Ráta sa len prírastok od posledného hlásenia, preto sa
 * nič nezdvojí a kroky spravené, kým služba nebežala, sa doplnia. Deň sa končí o 4:00 ako v jadre.
 */
class StepDays(
    var lastTotal: Long = -1,
    var lastMs: Long = 0,
    val days: MutableMap<LocalDate, Int> = sortedMapOf(),
) {
    fun add(total: Long, t: Long, zone: ZoneId = ZoneId.systemDefault()) {
        val known = lastTotal >= 0
        // Nižší súčet: telefón sa medzitým reštartoval a počíta od nuly.
        val fresh = (if (total >= lastTotal) total - lastTotal else total).toInt()
        val from = lastMs
        lastTotal = total
        lastMs = t
        if (!known || fresh == 0) return
        val day = dayOf(t, zone)
        val before = dayOf(from, zone)
        if (before >= day) {
            count(day, fresh)
            return
        }
        // Hlásenie cez hranicu dňa sa rozdelí podľa času. Pri dlhšej medzere staršie kroky nemajú deň.
        val start = day.atTime(DAY_END_HOUR, 0).atZone(zone).toInstant().toEpochMilli()
        val today = ceil(fresh * ((t - start).toDouble() / (t - from))).toInt().coerceIn(0, fresh)
        count(day, today)
        if (before == day.minusDays(1)) count(before, fresh - today)
    }

    private fun count(day: LocalDate, steps: Int) {
        if (steps > 0) days[day] = (days[day] ?: 0) + steps
    }

    fun save(context: Context) {
        val e = prefs(context).edit().putLong("total", lastTotal).putLong("ms", lastMs)
        for ((day, steps) in days) e.putInt("$DAY$day", steps)
        e.apply()
    }

    /** Zabudne napočítané dni. Súčet krokomera ostáva, inak by sa ďalšie hlásenie stratilo. */
    fun forget(context: Context) {
        days.clear()
        prefs(context).edit().clear().apply()
        save(context)
    }

    companion object {
        private const val DAY_END_HOUR = 4
        private const val DAY = "day:"

        fun dayOf(ms: Long, zone: ZoneId = ZoneId.systemDefault()): LocalDate =
            Instant.ofEpochMilli(ms).atZone(zone).toLocalDateTime().minusHours(DAY_END_HOUR.toLong()).toLocalDate()

        private fun prefs(context: Context) = context.getSharedPreferences("steps", Context.MODE_PRIVATE)

        fun load(context: Context): StepDays {
            val p = prefs(context)
            val days = sortedMapOf<LocalDate, Int>()
            for ((k, v) in p.all) if (k.startsWith(DAY)) days[LocalDate.parse(k.removePrefix(DAY))] = v as Int
            return StepDays(p.getLong("total", -1), p.getLong("ms", 0), days)
        }
    }
}
