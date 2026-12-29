package io.github.pietrobb.befitting

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.github.pietrobb.befitting.tracking.Tracking
import java.io.File
import kotlin.concurrent.thread

/** Volania z Dartu, ktoré nepotrebujú obrazovku. `false` = medzi ne nepatrí. */
fun callWithoutScreen(context: Context, call: MethodCall, result: MethodChannel.Result): Boolean {
    when (call.method) {
        "status" -> result.success(Tracking.status(context))
        "today" -> {
            Today(context).save(
                call.argument<String>("day")!!, call.argument<Int>("kcal")!!, call.argument<Int>("goal"),
                call.argument<Boolean>("weighed")!!, call.argument<Boolean>("closed")!!,
                call.argument<Int>("unconfirmed")!!,
                call.argument<List<Map<String, String>>>("favorites")!!.map { it["id"]!! to it["name"]!! },
            )
            TodayWidget.refresh(context)
            Reminders.hideDone(context)
            Background.plan(context, call.argument<Int>("waiting")!!, call.argument<Number>("backupAt")?.toLong())
            result.success(null)
        }
        "reminders" -> {
            Reminders.set(context, Reminder.WEIGH, call.argument<Int>("weigh"))
            Reminders.set(context, Reminder.CLOSE, call.argument<Int>("close"))
            Reminders.set(context, Reminder.CONFIRM, call.argument<Int>("confirm"))
            result.success(null)
        }
        "language" -> {
            Language.save(context, call.arguments as String)
            TodayWidget.refresh(context)
            Tracking.arm(context) // Prepíše aj trvalé upozornenie.
            result.success(null)
        }
        "saveToFolder" -> {
            val folder = Uri.parse(call.argument<String>("folder")!!)
            val file = File(call.argument<String>("path")!!)
            thread {
                val done = runCatching { BackupFolder(context, folder).save(file) }
                Handler(Looper.getMainLooper()).post {
                    done.fold({ result.success(null) }, { result.error("folder", it.message, null) })
                }
            }
        }
        else -> return false
    }
    return true
}
