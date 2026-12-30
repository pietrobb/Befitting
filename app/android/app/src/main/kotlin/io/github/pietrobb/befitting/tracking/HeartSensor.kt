package io.github.pietrobb.befitting.tracking

import android.annotation.SuppressLint
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import android.os.SystemClock
import java.util.UUID

/** Tep zo správy štandardnej služby Heart Rate, `null` = snímač sa nedotýka kože alebo správa nedáva zmysel. */
fun heartRate(message: ByteArray): Int? {
    if (message.size < 2) return null
    val flags = message[0].toInt()
    val knowsContact = flags and 0x04 != 0
    if (knowsContact && flags and 0x02 == 0) return null
    val wide = flags and 0x01 != 0
    if (wide && message.size < 3) return null
    val low = message[1].toInt() and 0xFF
    return (if (wide) low or ((message[2].toInt() and 0xFF) shl 8) else low).takeIf { it in 30..240 }
}

/**
 * Snímač tepu s Bluetooth LE. Rozumie štandardnej službe Heart Rate, ktorú majú hrudné pásy aj náramky.
 *
 * Pripojený je, len kým ho niekto potrebuje: beží záznam alebo je otvorená obrazovka snímača. Po výpadku ho hľadá znova.
 * Všetko okrem odpovedí systému beží na hlavnom vlákne.
 */
@SuppressLint("MissingPermission") // Bez povolenia sa nič nezačne, pozri [allowed].
class HeartSensor private constructor(private val context: Context) {
    private val main = Handler(Looper.getMainLooper())
    private val prefs = context.getSharedPreferences("heart", Context.MODE_PRIVATE)
    private val adapter get() = context.getSystemService(BluetoothManager::class.java)?.adapter

    private val users = mutableSetOf<String>()
    private val found = linkedMapOf<String, String>()
    private var searching = false
    private var scan: ScanCallback? = null
    private var gatt: BluetoothGatt? = null
    private var connected = false
    private var bpm = 0
    private var beatMs = 0L

    /** Každá prijatá hodnota, asi raz za sekundu. */
    var onBeat: ((Int) -> Unit)? = null

    val address: String? get() = prefs.getString("address", null)

    fun state(): Map<String, Any?> = mapOf(
        "state" to when {
            adapter == null -> "missing"
            !allowed(context) -> "denied"
            adapter?.isEnabled != true -> "off"
            else -> "ready"
        },
        "name" to prefs.getString("name", null),
        "connected" to connected,
        "bpm" to bpm.takeIf { connected && SystemClock.elapsedRealtime() - beatMs < FRESH_MS },
        "searching" to searching,
        "found" to found.map { (address, name) -> mapOf("address" to address, "name" to name) },
    )

    fun use(who: String) {
        if (users.add(who)) connect()
    }

    fun release(who: String) {
        users.remove(who)
        if (users.isEmpty()) disconnect()
    }

    /** Hľadá všetky snímače v okolí. */
    fun search() {
        found.clear()
        disconnect()
        searching = listen(ScanSettings.SCAN_MODE_LOW_LATENCY) {
            found[it.address] = it.name ?: it.address
        }
        main.removeCallbacks(stopSearch)
        if (searching) main.postDelayed(stopSearch, SEARCH_MS)
    }

    private val stopSearch = Runnable { endSearch() }

    fun endSearch() {
        if (!searching) return
        main.removeCallbacks(stopSearch)
        searching = false
        silence()
        connect()
    }

    fun pick(address: String, name: String) {
        prefs.edit().putString("address", address).putString("name", name).apply()
        if (searching) endSearch() else { disconnect(); connect() }
    }

    fun forget() {
        prefs.edit().clear().apply()
        found.clear()
        endSearch()
        disconnect()
    }

    /** Filter na adresu by vynechal snímače s náhodnou adresou, tú si preto porovná až volajúci. */
    private fun listen(mode: Int, seen: (BluetoothDevice) -> Unit): Boolean {
        silence()
        if (!allowed(context)) return false
        val scanner = adapter?.takeIf { it.isEnabled }?.bluetoothLeScanner ?: return false
        val callback = object : ScanCallback() {
            override fun onScanResult(type: Int, result: ScanResult) {
                main.post { if (scan === this) seen(result.device) }
            }

            override fun onScanFailed(code: Int) {
                Diag.log(context, "heart_error", "scan $code")
            }
        }
        val filter = ScanFilter.Builder().setServiceUuid(ParcelUuid(SERVICE)).build()
        return try {
            scanner.startScan(listOf(filter), ScanSettings.Builder().setScanMode(mode).build(), callback)
            scan = callback
            true
        } catch (e: RuntimeException) { // Povolenie alebo Bluetooth zmizli práve teraz.
            Diag.log(context, "heart_error", e.toString())
            false
        }
    }

    private fun silence() {
        val callback = scan ?: return
        scan = null
        try {
            adapter?.bluetoothLeScanner?.stopScan(callback)
        } catch (e: RuntimeException) {
            Diag.log(context, "heart_error", e.toString())
        }
    }

    /**
     * Najprv počká, kým sa snímač ohlási: priame pripojenie na adresu, ktorú telefón po reštarte nepozná, zlyhá.
     * Hľadanie sa pravidelne obnovuje: dlhé systém potichu utlmí a šieste za pol minúty rovnako potichu nespustí.
     * Tým sa zotaví aj zo zapnutia Bluetooth.
     */
    private fun connect() {
        main.removeCallbacks(retry)
        val wanted = address
        if (users.isEmpty() || wanted == null || gatt != null || searching) return
        listen(ScanSettings.SCAN_MODE_BALANCED) {
            if (it.address == wanted) {
                silence()
                if (gatt == null) open(it)
            }
        }
        main.postDelayed(retry, RETRY_MS)
    }

    private val retry = Runnable { connect() }

    private fun open(device: BluetoothDevice) {
        gatt = try {
            device.connectGatt(context, false, Link(), BluetoothDevice.TRANSPORT_LE)
        } catch (e: RuntimeException) {
            Diag.log(context, "heart_error", e.toString())
            null
        }
    }

    private fun disconnect() {
        main.removeCallbacks(retry)
        if (!searching) silence()
        close()
    }

    private fun close() {
        connected = false
        val g = gatt ?: return
        gatt = null
        try {
            g.disconnect()
            g.close()
        } catch (e: RuntimeException) {
            Diag.log(context, "heart_error", e.toString())
        }
    }

    private inner class Link : BluetoothGattCallback() {
        /** Odpovede už zatvoreného spojenia sa zahodia. */
        private fun on(g: BluetoothGatt, job: () -> Unit) = main.post { if (gatt === g) job() }

        override fun onConnectionStateChange(g: BluetoothGatt, status: Int, state: Int) {
            on(g) {
                if (state == BluetoothProfile.STATE_CONNECTED) {
                    g.discoverServices()
                } else if (state == BluetoothProfile.STATE_DISCONNECTED) {
                    Diag.log(context, "heart_lost", "$status")
                    close()
                    main.removeCallbacks(retry)
                    main.postDelayed(retry, PAUSE_MS)
                }
            }
        }

        @Suppress("DEPRECATION") // Nové volania sú až od Androidu 13, staré fungujú všade.
        override fun onServicesDiscovered(g: BluetoothGatt, status: Int) {
            on(g) {
                val rate = g.getService(SERVICE)?.getCharacteristic(MEASUREMENT)
                val notify = rate?.getDescriptor(NOTIFY)
                if (rate == null || notify == null) {
                    Diag.log(context, "heart_error", "service $status")
                    close()
                    main.removeCallbacks(retry)
                    main.postDelayed(retry, RETRY_MS)
                } else {
                    connected = true
                    g.setCharacteristicNotification(rate, true)
                    notify.value = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
                    g.writeDescriptor(notify)
                }
            }
        }

        override fun onCharacteristicChanged(g: BluetoothGatt, c: BluetoothGattCharacteristic, value: ByteArray) = beat(g, value)

        @Deprecated("Volá ju len Android 12 a starší")
        @Suppress("DEPRECATION")
        override fun onCharacteristicChanged(g: BluetoothGatt, c: BluetoothGattCharacteristic) {
            if (Build.VERSION.SDK_INT < 33) beat(g, c.value ?: return)
        }

        private fun beat(g: BluetoothGatt, value: ByteArray) {
            val rate = heartRate(value) ?: return
            on(g) {
                bpm = rate
                beatMs = SystemClock.elapsedRealtime()
                onBeat?.invoke(rate)
            }
        }
    }

    companion object {
        val PERMISSIONS =
            if (Build.VERSION.SDK_INT >= 31) {
                arrayOf("android.permission.BLUETOOTH_SCAN", "android.permission.BLUETOOTH_CONNECT")
            } else {
                arrayOf(Tracking.LOCATION) // Do Androidu 11 patrí hľadanie zariadení pod polohu.
            }

        private val SERVICE = UUID.fromString("0000180d-0000-1000-8000-00805f9b34fb")
        private val MEASUREMENT = UUID.fromString("00002a37-0000-1000-8000-00805f9b34fb")
        private val NOTIFY = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")
        private const val SEARCH_MS = 20_000L
        private const val RETRY_MS = 40_000L
        private const val PAUSE_MS = 10_000L
        private const val FRESH_MS = 10_000L

        @SuppressLint("StaticFieldLeak") // Drží len kontext celej appky.
        private var shared: HeartSensor? = null

        fun of(context: Context) = shared ?: HeartSensor(context.applicationContext).also { shared = it }

        fun allowed(context: Context) = PERMISSIONS.all { Tracking.granted(context, it) }
    }
}
