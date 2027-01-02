package io.github.pietrobb.befitting.tracking

import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.file.Files
import java.nio.file.StandardCopyOption
import java.util.TimeZone
import java.util.UUID

/**
 * Trasy v textových súboroch `<uuid>.track`, jeden riadok na udalosť, polia oddelené bodkočiarkou:
 *
 *     V;verzia            S;začiatok;ručne 0/1;posun od UTC v min
 *     A;BIKE|SCOOTER|SKATES|OTHER    čím sa ide, pri chôdzi riadok chýba
 *     P;čas;šírka;dĺžka;presnosť m;výška GPS|;rýchlosť m/s|
 *     B;čas;tlak hPa      K;čas;počet nových krokov
 *     N;čas;šírka;dĺžka;presnosť m   približná poloha z Wi-Fi a sietí, nepatrí do trasy
 *     R;čas;tep za minútu zo snímača
 *     M;čas;stav;dôvod    E;koniec;WALK|INDOOR|ASK|UNPLACED;dôvod
 *     Z;čas;výška m       výška terénu pri trase bez barometra, doplní ju appka pred E
 *     T;od;do             používateľ trasu orezal, pripisuje ho appka až za E
 *     D;od;do;značka      časť rozdeleného záznamu, časti majú rovnakú značku
 *     H;metre|;stúpanie|  pohyb zapísaný ručne, bez bodov
 *     O;MET;názov         činnosť z opisu, náročnosť odhadla AI
 *
 * Časy sú UTC v ms. Do súboru sa len pripisuje, takže pád poškodí nanajvýš posledný riadok.
 * V appke sa volá len cez [TrackWorker].
 */
class TrackStore(private val dir: File) {
    private var file: File? = null
    private var out: FileOutputStream? = null
    private val buffer = StringBuilder()
    private var lastSyncMs = 0L

    fun apply(e: Effect) {
        if (e is Effect.TrackBegin) {
            dir.mkdirs()
            open(File(dir, "${UUID.randomUUID()}.track"))
            val offsetMin = TimeZone.getDefault().getOffset(e.startMs) / 60_000
            buffer.append("V;1\nS;${e.startMs};${if (e.manual) 1 else 0};$offsetMin\n")
            if (!e.sport.bySteps) buffer.append("A;${e.sport}\n")
            flush()
            lastSyncMs = e.startMs
            return
        }
        if (out == null) return
        val t = when (e) {
            is Effect.TrackPoint -> e.fix.run {
                buffer.append("P;$timeMs;$lat;$lon;$accuracyM;${altitudeM ?: ""};${speedMps ?: ""}\n")
                timeMs
            }
            is Effect.TrackRough -> e.fix.run { buffer.append("N;$timeMs;$lat;$lon;$accuracyM\n"); timeMs }
            is Effect.TrackPressure -> { buffer.append("B;${e.timeMs};${e.hPa}\n"); e.timeMs }
            is Effect.TrackSteps -> { buffer.append("K;${e.timeMs};${e.count}\n"); e.timeMs }
            is Effect.TrackHeart -> { buffer.append("R;${e.timeMs};${e.bpm}\n"); e.timeMs }
            is Effect.StateChanged -> { buffer.append("M;${e.timeMs};${e.state};${e.reason}\n"); flush(); e.timeMs }
            is Effect.TrackEnd -> { end(e); return }
            is Effect.TrackBegin -> return
        }
        if (t - lastSyncMs >= SYNC_MS) {
            flush()
            lastSyncMs = t
        }
    }

    fun flush() {
        val o = out ?: return
        if (buffer.length == 0) return // nie isEmpty(): tá na starších Androidoch chýba
        o.write(buffer.toString().toByteArray())
        o.fd.sync()
        buffer.clear()
    }

    /** Nájde neuzavretú trasu a otvorí ju na pokračovanie. */
    fun resume(): Snapshot? {
        val f = openFiles().maxByOrNull { it.lastModified() } ?: return null
        val s = f.useLines { snapshot(it) }
        if (s == null) {
            f.delete() // Bez hlavičky niet čo obnoviť.
            return null
        }
        open(f)
        buffer.append('\n') // Oddelí prípadný useknutý riadok.
        flush()
        return s
    }

    fun hasOpen() = openFiles().isNotEmpty()

    private fun openFiles() = dir.listFiles { x -> x.extension == EXT }.orEmpty().filter { !ended(it) }

    /** Za koncom záznamu môže byť už len orezanie a rozdelenie, preto stačí koniec súboru. */
    private fun ended(f: File) = RandomAccessFile(f, "r").use { r ->
        val from = maxOf(0, r.length() - TAIL)
        r.seek(from)
        val lines = ByteArray((r.length() - from).toInt()).also { r.readFully(it) }.toString(Charsets.UTF_8).split('\n')
        // Prvý riadok je useknutý, ak sa nečíta od začiatku súboru.
        lines.drop(if (from > 0) 1 else 0).any { it.startsWith("E;") }
    }

    fun decide(id: String, keep: Boolean) {
        val f = byId(id) ?: return
        val end = f.readLines().lastOrNull { it.startsWith("E;") }?.split(';') ?: return
        rewrite(f, keepRoute = keep, endLine = "E;${end[1]};${if (keep) TrackKind.WALK else TrackKind.INDOOR};${end[3]}")
    }

    fun delete(id: String) {
        byId(id)?.takeIf { it != file }?.delete()
    }

    fun byId(id: String): File? {
        val uuid = runCatching { UUID.fromString(id).toString() }.getOrNull() ?: return null
        return File(dir, "$uuid.$EXT").takeIf { it.exists() }
    }

    private fun open(f: File) {
        out?.close()
        file = f
        out = FileOutputStream(f, true)
        buffer.clear()
    }

    private fun end(e: Effect.TrackEnd) {
        val line = "E;${e.endMs};${e.kind};${e.reason}"
        buffer.append(line).append('\n')
        flush()
        out?.close()
        out = null
        val f = file
        file = null
        if ((e.kind == TrackKind.INDOOR || e.kind == TrackKind.UNPLACED) && f != null) rewrite(f, keepRoute = false, endLine = line)
    }

    /** Prepíše súbor cez dočasný, aby pád uprostred nezničil pôvodný. */
    private fun rewrite(f: File, keepRoute: Boolean, endLine: String) {
        val tmp = File(dir, "${f.name}.tmp")
        FileOutputStream(tmp).use { o ->
            val text = f.readLines()
                .filter { !it.startsWith("E;") && (keepRoute || it.take(2) !in ROUTE_LINES) }
                .plus(endLine).joinToString("\n", postfix = "\n")
            o.write(text.toByteArray())
            o.fd.sync()
        }
        Files.move(tmp.toPath(), f.toPath(), StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE)
    }

    private fun snapshot(lines: Sequence<String>): Snapshot? {
        var startMs: Long? = null
        var manual = false
        var lastMotion = 0L
        var sport = Sport.WALK
        var anchor: Fix? = null
        val home = HomeRadius()
        for (line in lines) {
            val p = line.split(';')
            runCatching {
                when (p[0]) {
                    "S" -> { startMs = p[1].toLong(); manual = p[2] == "1"; lastMotion = p[1].toLong() }
                    "A" -> sport = Sport.of(p[1])
                    "K" -> lastMotion = p[1].toLong()
                    "P" -> if (p.size == 7) {
                        val fix = Fix(p[1].toLong(), p[2].toDouble(), p[3].toDouble(), p[4].toFloat(), null, null)
                        home.add(fix)
                        if (!sport.bySteps && fix.accuracyM <= MotionMachine.MAX_ACCURACY_M) {
                            val from = anchor ?: fix.also { anchor = it }
                            if (distanceM(from.lat, from.lon, fix.lat, fix.lon) >= MotionMachine.MIN_ROLL_M) {
                                anchor = fix
                                lastMotion = fix.timeMs
                            }
                        }
                    }
                    "N" -> if (p.size == 5) {
                        home.addRough(Fix(p[1].toLong(), p[2].toDouble(), p[3].toDouble(), p[4].toFloat(), null, null))
                    }
                }
            }
        }
        return startMs?.let { Snapshot(it, manual, home, lastMotion, sport) }
    }

    companion object {
        const val TAIL = 4096
        private const val EXT = "track"
        private val ROUTE_LINES = setOf("P;", "N;", "B;")
        private const val SYNC_MS = 15_000L
    }
}
