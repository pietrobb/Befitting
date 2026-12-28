package io.github.pietrobb.befitting.tracking

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.util.UUID
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit

/** Vlákno testu tu hrá hlavné vlákno: výsledky naň prídu cez [main]. */
class TrackWorkerTest {
    @get:Rule val tmp = TemporaryFolder()
    private val thread = Executors.newSingleThreadExecutor()
    private val main = LinkedBlockingQueue<Runnable>()
    private lateinit var worker: TrackWorker

    @Before fun setUp() { worker = TrackWorker(TrackStore(tmp.root), thread) { main.add(it) } }
    @After fun tearDown() { thread.shutdownNow() }

    private fun deliver() = main.poll(5, TimeUnit.SECONDS)!!.run()
    private fun file(): File = tmp.root.listFiles()!!.single { it.extension == "track" }

    @Test fun `na subory siaha len vlastne vlakno a volajuci neckaka`() {
        val disk = CountDownLatch(1)
        thread.execute { disk.await() } // Pomalý disk.
        var open: Boolean? = null
        worker.apply(Effect.TrackBegin(1_000, false))
        worker.hasOpen { open = it }
        assertEquals("bez disku sa nič nezapísalo a volanie sa vrátilo", 0, tmp.root.listFiles()!!.size)
        assertTrue(main.isEmpty())
        disk.countDown()
        deliver()
        assertEquals(true, open)
    }

    @Test fun `zapis, obnova a rozhodnutie idu v poradi`() {
        worker.apply(Effect.TrackBegin(1_000, true))
        worker.apply(Effect.TrackSteps(2_000, 7))
        worker.apply(Effect.TrackEnd(5_000, TrackKind.ASK, "user"))
        var resumed: Snapshot? = Snapshot(0, false, HomeRadius(), 0, Sport.WALK)
        worker.resume { resumed = it }
        deliver()
        assertEquals(null, resumed)
        var done = false
        worker.decide(file().nameWithoutExtension, keep = false) { done = true }
        deliver()
        assertTrue(done)
        assertTrue(file().readText().contains("E;5000;INDOOR;user"))
        worker.delete(file().nameWithoutExtension) {}
        deliver()
        assertEquals(0, tmp.root.listFiles()!!.size)
    }

    @Test fun `pred koncom sluzby sa pocka, kym je vsetko na disku`() {
        worker.apply(Effect.TrackBegin(1_000, false))
        worker.apply(Effect.TrackSteps(2_000, 7))
        worker.flushNow()
        assertTrue(file().readText().contains("K;2000;7"))
    }

    @Test fun `vysledok pride na hlavne vlakno`() {
        var ran: Thread? = null
        var asked: Thread? = null
        thread.execute { asked = Thread.currentThread() }
        worker.whenDone { ran = Thread.currentThread() }
        deliver()
        assertEquals(Thread.currentThread(), ran)
        assertNotEquals(asked, ran)
    }

    private fun track(vararg lines: String) =
        File(tmp.root, "${UUID.randomUUID()}.track").apply { writeText(lines.joinToString("\n", postfix = "\n")) }

    @Test fun `ukonceny zaznam spozna z konca dlheho suboru aj po orezani a rozdeleni`() {
        val body = Array(20_000) { "K;${it * 1000};2" }
        track("V;1", "S;0;0;60", *body, "E;20000000;WALK;still", "D;0;9000000;${UUID.randomUUID()}", "T;1000;8000000")
        assertFalse(TrackStore(tmp.root).hasOpen())
        val open = track("V;1", "S;0;0;60", *body)
        assertTrue(TrackStore(tmp.root).hasOpen())
        assertNotNull(TrackStore(tmp.root).resume())
        assertTrue(open.readText().endsWith("\n\n"))
    }

    @Test fun `useknuty riadok na zaciatku citaneho konca nie je koniec zaznamu`() {
        // Pri každej dĺžke výplne sa čítanie začne inde, raz aj uprostred „IDLE;“.
        for (pad in 0..40) {
            val f = track("V;1", "S;0;0;60", "M;1;IDLE;${"x".repeat(TrackStore.TAIL - 40 + pad)}")
            assertTrue("$pad", TrackStore(tmp.root).hasOpen())
            f.delete()
        }
    }
}
