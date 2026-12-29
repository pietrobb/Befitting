package io.github.pietrobb.befitting

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor.DartEntrypoint
import io.flutter.plugin.common.MethodChannel
import io.github.pietrobb.befitting.tracking.Diag

/** Jedlá čakajúce na AI a týždenná záloha aj bez otvorenej appky. Kedy, povie Dart cez [plan], spustí to systém. */
object Background {
    private const val MEALS = "meals"
    private const val BACKUP = "backup"
    private const val AT = "at"

    /** Čísla prác v systéme, meniť sa nesmú. */
    private val ids = mapOf(MEALS to 1, BACKUP to 2)

    private const val CLOSE_MS = 10_000L
    private const val MINUTE_MS = 60_000L

    private lateinit var app: Context
    private val main = Handler(Looper.getMainLooper())
    private val queue = WorkQueue({ hidden() }, { main.postDelayed(it, CLOSE_MS) })

    /** Posledný čas zálohy od Dartu, `null` = vypnutá. Po štarte procesu ešte nie je známy. */
    private var backupAt: Long? = null
    private var known = false

    fun screenOn(context: Context, channel: MethodChannel): Worker {
        app = context.applicationContext
        return DartWorker(channel, null).also(queue::screenOn)
    }

    fun screenOff(worker: Worker) = queue.screenOff(worker)

    fun whenFree(then: () -> Unit) = queue.whenFree(then)

    fun plan(context: Context, waiting: Int, at: Long?) {
        backupAt = at
        known = true
        // Naplánovanie bežiacej práce by ju zastavilo, tá sa preplánuje po skončení.
        if (!queue.has(MEALS)) planMeals(context, waiting)
        if (!queue.has(BACKUP) && pending(context, BACKUP)?.extras?.getLong(AT) != at) planBackup(context, at, 0)
    }

    private fun jobs(context: Context) = context.getSystemService(JobScheduler::class.java)
    private fun pending(context: Context, name: String) = jobs(context).getPendingJob(ids[name]!!)
    private fun job(context: Context, name: String) =
        JobInfo.Builder(ids[name]!!, ComponentName(context, WorkService::class.java)).setPersisted(true)

    private fun planMeals(context: Context, waiting: Int) {
        if (waiting == 0) return jobs(context).cancel(ids[MEALS]!!)
        // Naplánovaná sa nemení, inak by sa čakanie po neúspechu začínalo zakaždým od začiatku.
        if (pending(context, MEALS) != null) return
        jobs(context).schedule(
            job(context, MEALS)
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                .setBackoffCriteria(5 * MINUTE_MS, JobInfo.BACKOFF_POLICY_EXPONENTIAL)
                .build(),
        )
    }

    private fun planBackup(context: Context, at: Long?, pauseMs: Long) {
        if (at == null) return jobs(context).cancel(ids[BACKUP]!!)
        jobs(context).schedule(
            job(context, BACKUP)
                .setMinimumLatency(maxOf(at - System.currentTimeMillis(), pauseMs))
                .setRequiresBatteryNotLow(true)
                .setExtras(PersistableBundle().apply { putLong(AT, at) })
                .build(),
        )
    }

    fun start(service: WorkService, params: JobParameters) {
        app = service.applicationContext
        val name = nameOf(params)
        Diag.log(app, "work", name)
        queue.add(
            WorkQueue.Job(name) { again ->
                Diag.log(app, "work_end", "$name $again")
                service.jobFinished(params, again && name == MEALS)
                // Nespravená záloha, napríklad počas trasy, sa skúsi o hodinu.
                if (name == BACKUP) {
                    planBackup(app, if (known) backupAt else params.extras.getLong(AT), 60 * MINUTE_MS)
                }
            },
        )
    }

    fun stop(params: JobParameters) = queue.cancel(nameOf(params))

    private fun nameOf(params: JobParameters) = ids.entries.first { it.value == params.jobId }.key

    /** Dart bez obrazovky, začína funkciou `background` v main.dart. */
    private fun hidden(): Worker {
        val engine = FlutterEngine(app)
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "befitting/tracking")
        channel.setMethodCallHandler { call, result -> if (!callWithoutScreen(app, call, result)) result.notImplemented() }
        val code = FlutterInjector.instance().flutterLoader().findAppBundlePath()
        engine.dartExecutor.executeDartEntrypoint(DartEntrypoint(code, "background"))
        return DartWorker(channel, engine)
    }
}

/** Prvá správa počká v kanáli, kým sa jej Dart začne venovať. */
private class DartWorker(private val channel: MethodChannel, private val engine: FlutterEngine?) : Worker {
    override fun work(job: String, done: (Boolean) -> Unit) = channel.invokeMethod("work", job, Reply { done(it != false) })
    override fun stop(done: () -> Unit) = channel.invokeMethod("stop", null, Reply { done() })
    override fun destroy() { engine?.destroy() }

    private class Reply(private val done: (Any?) -> Unit) : MethodChannel.Result {
        override fun success(result: Any?) = done(result)
        override fun error(code: String, message: String?, details: Any?) = done(null)
        override fun notImplemented() = done(null)
    }
}

class WorkService : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        Background.start(this, params)
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        Background.stop(params)
        return true
    }
}
