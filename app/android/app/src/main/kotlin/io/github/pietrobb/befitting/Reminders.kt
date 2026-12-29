package io.github.pietrobb.befitting

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import io.github.pietrobb.befitting.tracking.StepDays
import java.time.LocalTime
import java.time.ZonedDateTime

/** Čo telefón vie o dnešku bez otvorenej appky. Posiela to Dart po každej zmene. */
class Today(context: Context) {
    private val prefs = context.getSharedPreferences("today", Context.MODE_PRIVATE)
    private val fresh = prefs.getString("day", null) == StepDays.dayOf(System.currentTimeMillis()).toString()

    /** Hodnoty zo včerajška už neplatia. */
    val kcal = if (fresh) prefs.getInt("kcal", 0) else 0
    val goal = prefs.getInt("goal", 0)

    /** Obľúbené jedlá do widgetu, id a názov. Platia v každý deň. */
    val favorites = favoritesOf(prefs.getString("favorites", null))
    fun done(what: Reminder) = fresh && prefs.getBoolean(what.done, false)

    fun save(
        day: String, kcal: Int, goal: Int?, weighed: Boolean, closed: Boolean, favorites: List<Pair<String, String>>,
    ) = prefs.edit()
        .putString("favorites", favoritesText(favorites))
        .putString("day", day).putInt("kcal", kcal).putInt("goal", goal ?: 0)
        .putBoolean(Reminder.WEIGH.done, weighed).putBoolean(Reminder.CLOSE.done, closed).apply()
}

/** Riadok na jedlo: id, tabulátor, názov. */
fun favoritesText(all: List<Pair<String, String>>) =
    all.joinToString("\n") { (id, name) -> "$id\t${name.replace(Regex("\\s+"), " ")}" }

fun favoritesOf(text: String?) =
    text.orEmpty().lines().filter { '\t' in it }.map { it.substringBefore('\t') to it.substringAfter('\t') }

enum class Reminder(val done: String, val title: Int, val text: Int) {
    WEIGH("weighed", R.string.remind_weigh, R.string.remind_weigh_text),
    CLOSE("closed", R.string.remind_close, R.string.remind_close_text),
}

/** Najviac dve pripomienky denne. Čas je približný, presný budík by si pýtal ďalšie povolenie. */
object Reminders {
    private const val CHANNEL = "reminders"
    private const val OFF = -1

    private fun prefs(context: Context) = context.getSharedPreferences("reminders", Context.MODE_PRIVATE)

    /** Minúty od polnoci. Nezmenený čas sa neprestavuje, oneskorený budík by sa tým preskočil. */
    fun set(context: Context, what: Reminder, minutes: Int?) {
        if (prefs(context).getInt(what.name, OFF) == (minutes ?: OFF)) return
        prefs(context).edit().putInt(what.name, minutes ?: OFF).apply()
        arm(context, what)
    }

    fun arm(context: Context) = Reminder.values().forEach { arm(context, it) }

    fun arm(context: Context, what: Reminder) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val minutes = prefs(context).getInt(what.name, OFF)
        val fire = PendingIntent.getBroadcast(
            context, what.ordinal, Intent(context, ReminderReceiver::class.java).setAction(what.name),
            PendingIntent.FLAG_IMMUTABLE,
        )
        if (minutes == OFF) return alarms.cancel(fire)
        val now = ZonedDateTime.now()
        val today = now.with(LocalTime.of(minutes / 60, minutes % 60))
        val next = if (today.isAfter(now)) today else today.plusDays(1)
        // Bez okna by si systém pri nepresnom budíku vyhradil celú hodinu, 10 minút je najmenej, čo dovolí.
        alarms.setWindow(AlarmManager.RTC_WAKEUP, next.toInstant().toEpochMilli(), 10 * 60_000L, fire)
    }

    fun show(context: Context, what: Reminder) {
        if (Today(context).done(what)) return
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, context.text(R.string.channel_reminders), NotificationManager.IMPORTANCE_DEFAULT),
        )
        val open = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java).setAction(if (what == Reminder.CLOSE) TodayWidget.FOOD else null),
            PendingIntent.FLAG_IMMUTABLE,
        )
        manager.notify(
            10 + what.ordinal,
            Notification.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_cloche)
                .setContentTitle(context.text(what.title))
                .setContentText(context.text(what.text))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build(),
        )
    }

    /** Splnenú pripomienku netreba nechať visieť. */
    fun hideDone(context: Context) {
        val today = Today(context)
        val manager = context.getSystemService(NotificationManager::class.java)
        for (r in Reminder.values()) if (today.done(r)) manager.cancel(10 + r.ordinal)
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val what = Reminder.values().firstOrNull { it.name == intent.action } ?: return
        Reminders.show(context, what)
        Reminders.arm(context, what)
    }
}
