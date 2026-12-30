package io.github.pietrobb.befitting

import android.annotation.SuppressLint
import android.app.Activity
import android.bluetooth.BluetoothAdapter
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.speech.RecognizerIntent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.github.pietrobb.befitting.tracking.Diag
import io.github.pietrobb.befitting.tracking.HeartSensor
import io.github.pietrobb.befitting.tracking.Tracking
import io.github.pietrobb.befitting.tracking.TrackingService
import java.io.File
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var dictation: MethodChannel.Result? = null
    private var scanning: MethodChannel.Result? = null
    private var choosing: MethodChannel.Result? = null
    private var worker: Worker? = null
    private val health by lazy { Health(this) }

    /** Čaká na miesto, ktoré používateľ vyberie: čo uložiť, alebo `null` pri otváraní súboru. */
    private var picking: Pair<File?, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "befitting/tracking")
        channel.setMethodCallHandler(::onCall)
        worker = Background.screenOn(this, channel)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        worker?.let(Background::screenOff)
        health.close()
        HeartSensor.of(this).run { endSearch(); release(HEART_USER) }
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onResume() {
        super.onResume()
        Diag.log(this, "app_open", "")
        Tracking.arm(this) // Napraví sledovanie, ktoré systém medzitým zastavil.
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            // Prvé volanie obrazovky. Práca bez nej musí najprv zavrieť dáta.
            "status" -> Background.whenFree { result.success(Tracking.status(this)) }
            "setEnabled" -> { Tracking.setEnabled(this, call.arguments as Boolean) { result.success(null) } }
            "goOut" -> result.success(Tracking.start(this, TrackingService.ACTION_MANUAL_START, call.arguments as String))
            "stop" -> result.success(Tracking.start(this, TrackingService.ACTION_MANUAL_STOP))
            "decide" -> {
                Tracking.files(this).decide(call.argument<String>("id")!!, call.argument<Boolean>("keep")!!) {
                    result.success(null)
                }
            }
            "delete" -> { Tracking.files(this).delete(call.arguments as String) { result.success(null) } }
            "fix" -> { fix(call.arguments as String); result.success(null) }
            "askNotifications" -> { if (!askedNotifications) askNotifications(); result.success(null) }
            "launchedBy" -> result.success(launchedBy())
            "comeBack" -> {
                val top = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                startActivity(Intent(this, MainActivity::class.java).addFlags(top))
                result.success(null)
            }
            "dictate" -> dictate(result)
            "scan" -> scan(result)
            "share" -> { share(); result.success(null) }
            "exportDir" -> result.success(exportDir().path)
            "sendFile" -> { send(File(call.arguments as String)); result.success(null) }
            "saveFile" -> {
                val file = File(call.arguments as String)
                val where = Intent(Intent.ACTION_CREATE_DOCUMENT).setType(typeOf(file)).putExtra(Intent.EXTRA_TITLE, file.name)
                pick(where, file, result)
            }
            // Typ súboru ZIP hlási každý správca súborov inak, preto sa ponúkne všetko.
            "openFile" -> pick(Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*"), null, result)
            "pickFolder" -> {
                val where = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                    .addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                try {
                    startActivityForResult(where, FOLDER)
                    choosing?.success(null)
                    choosing = result
                } catch (e: ActivityNotFoundException) {
                    result.error("missing", e.message, null)
                }
            }
            "saveToGallery" -> {
                val photo = File(call.arguments as String)
                thread {
                    val done = runCatching { Gallery.save(this, photo) }
                    runOnUiThread { done.fold({ result.success(null) }, { result.error("gallery", it.message, null) }) }
                }
            }
            "heart" -> { heart(call); result.success(HeartSensor.of(this).state()) }
            "forgetSteps" -> {
                Tracking.stepDays(this).forget(this)
                Diag.file(this).delete()
                File(filesDir, "diag-old.csv").delete()
                // Aj dočasné kópie fotiek z fotoaparátu a exporty.
                cacheDir.listFiles().orEmpty().forEach { it.deleteRecursively() }
                result.success(null)
            }
            else -> if (!health.call(call, result) && !callWithoutScreen(this, call, result)) result.notImplemented()
        }
    }

    /** Otvorí systémovú otázku alebo nastavenie, ktoré chýba. */
    @SuppressLint("BatteryLife") // Dlhodobé sledovanie trasy je povolený dôvod, pred vydaním na Play overiť.
    private fun fix(what: String) {
        val app = Uri.fromParts("package", packageName, null)
        when (what) {
            "location" -> ask(Tracking.LOCATION, "android.permission.ACCESS_COARSE_LOCATION")
            "background" -> ask(Tracking.BACKGROUND)
            "activity" -> ask(Tracking.ACTIVITY)
            // Po druhom odmietnutí systém otázku už neukáže, vtedy pomôžu len nastavenia.
            "notifications" ->
                if (Build.VERSION.SDK_INT >= 33 &&
                    (!askedNotifications || shouldShowRequestPermissionRationale(Tracking.NOTIFICATIONS))
                ) {
                    askNotifications()
                } else {
                    startActivity(
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
                    )
                }
            "battery" -> startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, app))
            "gpsOn" -> startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
            "settings" -> startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app))
        }
    }

    /** Obrazovka snímača tepu. Jej stav si pýta sama každú sekundu. */
    private fun heart(call: MethodCall) {
        val sensor = HeartSensor.of(this)
        when (call.argument<String>("do")) {
            "open" -> sensor.use(HEART_USER)
            "close" -> { sensor.endSearch(); sensor.release(HEART_USER) }
            "search" -> sensor.search()
            "pick" -> sensor.pick(call.argument<String>("address")!!, call.argument<String>("name")!!)
            "forget" -> sensor.forget()
            "allow" -> {
                val before = asked.getBoolean("bluetooth", false)
                // Po druhom odmietnutí systém otázku už neukáže, vtedy pomôžu len nastavenia.
                if (before && HeartSensor.PERMISSIONS.none(::shouldShowRequestPermissionRationale)) {
                    fix("settings")
                } else {
                    asked.edit().putBoolean("bluetooth", true).apply()
                    ask(*HeartSensor.PERMISSIONS)
                }
            }
            "turnOn" -> try {
                startActivity(Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE))
            } catch (e: SecurityException) {
                startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
            }
        }
    }

    private val asked by lazy { getSharedPreferences("asked", MODE_PRIVATE) }
    private val askedNotifications get() = asked.getBoolean("notifications", false)

    private fun askNotifications() {
        if (Build.VERSION.SDK_INT < 33) return
        asked.edit().putBoolean("notifications", true).apply()
        ask(Tracking.NOTIFICATIONS)
    }

    /** Rozpoznanie reči poskytuje telefón, appka zvuk nenahráva ani nepotrebuje povolenie na mikrofón. */
    private fun dictate(result: MethodChannel.Result) {
        val listen = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, Language.of(this).toLanguageTag())
        try {
            startActivityForResult(listen, DICTATION)
            dictation?.success(null)
            dictation = result
        } catch (e: ActivityNotFoundException) {
            result.error("missing", e.message, null)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    /** Ťuknutie na widget alebo pripomienku platí raz, návrat zo zoznamu posledných appiek ho nesmie zopakovať. */
    private fun launchedBy(): String? {
        val action = intent.action
        val by = when {
            action == TodayWidget.FOOD -> "food"
            action == TodayWidget.CONFIRM -> "confirm"
            action == TodayWidget.ADD_MEAL -> "meal"
            action == TodayWidget.GO_OUT -> "goOut"
            action?.startsWith(TodayWidget.FAVORITE) == true -> "favorite:" + action.removePrefix(TodayWidget.FAVORITE)
            else -> null
        }
        if (by != null) intent.action = Intent.ACTION_MAIN
        return by.takeIf { intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0 }
    }

    /** Povolenie na fotoaparát si obrazovka čítačky vypýta sama. */
    private fun scan(result: MethodChannel.Result) {
        startActivityForResult(Scanner.intent(this) ?: return result.notImplemented(), SCAN)
        scanning?.success(null)
        scanning = result
    }

    @Deprecated("FlutterActivity nemá novšiu náhradu")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == Health.REQUEST) return health.asked()
        if (requestCode == FILE) return picked(data?.data.takeIf { resultCode == Activity.RESULT_OK })
        if (requestCode == FOLDER) {
            val folder = data?.data.takeIf { resultCode == Activity.RESULT_OK }
            // Bez trvalého povolenia by záloha po reštarte telefónu prestala fungovať.
            if (folder != null) BackupFolder(this, folder).keep()
            choosing?.success(folder?.let { mapOf("uri" to "$it", "name" to BackupFolder(this, it).name()) })
            choosing = null
        }
        if (requestCode == SCAN) {
            scanning?.success(Scanner.code(resultCode, data))
            scanning = null
        }
        if (requestCode != DICTATION) return
        val said = data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
        dictation?.success(if (resultCode == Activity.RESULT_OK) said else null)
        dictation = null
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == Health.REQUEST) health.asked()
    }

    private companion object {
        const val DICTATION = 7301
        const val FILE = 7302
        const val SCAN = 7303
        const val FOLDER = 7304
        const val HEART_USER = "screen"
    }

    private fun pick(intent: Intent, file: File?, result: MethodChannel.Result) {
        try {
            startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), FILE)
            picking?.second?.success(null)
            picking = file to result
        } catch (e: ActivityNotFoundException) {
            result.error("missing", e.message, null)
        }
    }

    /** Skopíruje súbor na vybraté miesto alebo z neho. Môže to byť aj pomalý cloud, preto mimo hlavného vlákna. */
    private fun picked(uri: Uri?) {
        val (file, result) = picking ?: return
        picking = null
        if (uri == null) return result.success(null)
        thread {
            val done = runCatching {
                if (file != null) {
                    contentResolver.openOutputStream(uri, "wt")!!.use { o -> file.inputStream().use { it.copyTo(o) } }
                    file.path
                } else {
                    val copy = File(exportDir(), "obnova.zip")
                    contentResolver.openInputStream(uri)!!.use { i -> copy.outputStream().use { i.copyTo(it) } }
                    copy.path
                }
            }
            runOnUiThread { done.fold(result::success) { result.error("file", it.message, null) } }
        }
    }

    /** Prázdny priečinok na jeden export. Súkromné súbory v ňom nezostávajú dlhšie než do ďalšieho. */
    private fun exportDir() = File(cacheDir, "export").apply { deleteRecursively(); mkdirs() }

    private fun typeOf(file: File) = if (file.extension == "gpx") "application/gpx+xml" else "application/zip"

    private fun send(file: File) {
        val uri = FileProvider.getUriForFile(this, "$packageName.files", file)
        val send = Intent(Intent.ACTION_SEND).setType(typeOf(file))
            .putExtra(Intent.EXTRA_STREAM, uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        startActivity(Intent.createChooser(send, null))
    }

    private fun ask(vararg permissions: String) {
        if (Build.VERSION.SDK_INT >= 23) requestPermissions(permissions, 1)
    }

    private fun share() {
        val zip = File(exportDir(), "befitting-trasy.zip")
        ZipOutputStream(zip.outputStream()).use { z ->
            val tracks = Tracking.tracksDir(this).listFiles().orEmpty().filter { it.extension == "track" }
            for (f in tracks + Diag.file(this)) {
                if (!f.exists()) continue
                z.putNextEntry(ZipEntry(f.name))
                f.inputStream().use { it.copyTo(z) }
            }
        }
        send(zip)
    }
}
