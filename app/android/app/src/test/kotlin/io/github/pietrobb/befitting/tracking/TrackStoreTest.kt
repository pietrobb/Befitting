package io.github.pietrobb.befitting.tracking

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File

class TrackStoreTest {
    @get:Rule val tmp = TemporaryFolder()
    private lateinit var store: TrackStore

    @Before fun setUp() { store = TrackStore(tmp.root) }

    private fun fix(t: Long, lat: Double = 10.0, acc: Float = 5f) = Fix(t, lat, 20.0, acc, 210.5, 1.4f)
    private fun begin(manual: Boolean = false) = store.apply(Effect.TrackBegin(1_000, manual))
    private fun file(): File = tmp.root.listFiles()!!.single { it.extension == "track" }

    @Test fun `zapise riadky v poradi`() {
        begin()
        store.apply(Effect.TrackPoint(fix(2_000)))
        store.apply(Effect.TrackPressure(2_500, 990.25f))
        store.apply(Effect.TrackSteps(3_000, 12))
        store.apply(Effect.StateChanged(4_000, State.PAUSED, "still"))
        store.apply(Effect.TrackEnd(5_000, TrackKind.WALK, "still"))
        val lines = file().readLines()
        assertEquals("V;1", lines[0])
        assertTrue(lines[1].startsWith("S;1000;0;"))
        assertEquals("P;2000;10.0;20.0;5.0;210.5;1.4", lines[2])
        assertEquals("B;2500;990.25", lines[3])
        assertEquals("K;3000;12", lines[4])
        assertEquals("M;4000;PAUSED;still", lines[5])
        assertEquals("E;5000;WALK;still", lines[6])
    }

    @Test fun `data su na disku najneskor po 15 sekundach`() {
        begin()
        store.apply(Effect.TrackPoint(fix(10_000)))
        store.apply(Effect.TrackPoint(fix(26_000)))
        // Druhá inštancia vidí len to, čo je naozaj v súbore, nie vyrovnávaciu pamäť prvej.
        assertTrue(file().readText().contains("P;26000;"))
    }

    @Test fun `bez zaznamu sa nic nezapise`() {
        store.apply(Effect.StateChanged(1_000, State.CANDIDATE, "system"))
        store.apply(Effect.TrackSteps(1_000, 5))
        assertEquals(0, tmp.root.listFiles()!!.size)
    }

    @Test fun `obnova precita zaciatok, posledny pohyb a opustenie domu`() {
        begin(manual = true)
        store.apply(Effect.TrackPoint(fix(2_000)))
        store.apply(Effect.TrackSteps(20_000, 15))
        for (i in 1..3) store.apply(Effect.TrackPoint(fix(20_000L + i * 5_000, lat = 10.001)))
        store.flush()
        val s = TrackStore(tmp.root).resume()!!
        assertEquals(1_000, s.startMs)
        assertTrue(s.manual)
        assertEquals(2_000, s.home.start!!.timeMs)
        assertEquals(20_000, s.lastMotionMs)
        assertEquals(35_000L, s.home.leftMs)
    }

    @Test fun `obnova jazdy na bicykli pozna posledny pohyb z GPS`() {
        store.apply(Effect.TrackBegin(1_000, true, Sport.BIKE))
        for (i in 0..4) store.apply(Effect.TrackPoint(fix(10_000L + i * 10_000, lat = 10.0 + minOf(i, 3) * 0.001)))
        store.flush()
        assertEquals("A;BIKE", file().readLines()[2])
        val s = TrackStore(tmp.root).resume()!!
        assertEquals(Sport.BIKE, s.sport)
        assertEquals(40_000, s.lastMotionMs)
    }

    @Test fun `obnova pozna aj zaciatok z Wi-Fi`() {
        begin()
        store.apply(Effect.TrackRough(fix(2_000, acc = 20f)))
        store.flush()
        assertTrue(file().readLines().contains("N;2000;10.0;20.0;20.0"))
        val home = TrackStore(tmp.root).resume()!!.home
        assertEquals(2_000, home.start!!.timeMs)
        assertNull(home.firstGpsMs)
    }

    @Test fun `pohyb bez GPS nema v subore ziadnu polohu`() {
        begin()
        store.apply(Effect.TrackPoint(fix(2_000, acc = 90f)))
        store.apply(Effect.TrackRough(fix(2_500)))
        store.apply(Effect.TrackSteps(3_000, 12))
        store.apply(Effect.TrackEnd(5_000, TrackKind.UNPLACED, "still"))
        assertEquals("VSKE", file().readLines().map { it.first() }.joinToString(""))
    }

    @Test fun `obnova pokracuje v tom istom subore aj po useknutom riadku`() {
        begin()
        store.apply(Effect.TrackSteps(20_000, 15))
        store.flush()
        file().appendText("P;25000;10.0;2")
        val again = TrackStore(tmp.root)
        assertNotNull(again.resume())
        again.apply(Effect.TrackPoint(fix(30_000)))
        again.apply(Effect.TrackEnd(31_000, TrackKind.WALK, "still"))
        assertTrue(file().readLines().contains("P;30000;10.0;20.0;5.0;210.5;1.4"))
        assertNull(TrackStore(tmp.root).resume())
    }

    @Test fun `uzavreta trasa sa neobnovuje`() {
        begin()
        store.apply(Effect.TrackEnd(5_000, TrackKind.WALK, "still"))
        assertNull(TrackStore(tmp.root).resume())
    }

    @Test fun `pohyb doma nema v subore polohu ani tlak`() {
        begin()
        store.apply(Effect.TrackPoint(fix(2_000)))
        store.apply(Effect.TrackPressure(2_500, 990f))
        store.apply(Effect.TrackSteps(3_000, 12))
        store.apply(Effect.TrackEnd(5_000, TrackKind.INDOOR, "still"))
        val tags = file().readLines().map { it.first() }
        assertFalse('P' in tags)
        assertFalse('B' in tags)
        assertTrue('K' in tags)
        assertTrue('E' in tags)
    }

    @Test fun `tep zostane aj pri pohybe doma`() {
        begin()
        store.apply(Effect.TrackHeart(2_000, 124))
        store.apply(Effect.TrackEnd(5_000, TrackKind.INDOOR, "still"))
        assertTrue(file().readLines().contains("R;2000;124"))
    }

    @Test fun `rozhodnutie o rucnom zazname`() {
        begin(manual = true)
        store.apply(Effect.TrackPoint(fix(2_000)))
        store.apply(Effect.TrackEnd(5_000, TrackKind.ASK, "user"))
        val id = file().nameWithoutExtension
        store.decide(id, keep = true)
        assertTrue(file().readText().contains("E;5000;WALK;user"))
        assertTrue(file().readText().contains("P;2000;"))
        store.decide(id, keep = false)
        assertTrue(file().readText().contains("E;5000;INDOOR;user"))
        assertFalse(file().readText().contains("P;2000;"))
    }

    @Test fun `zmazanie prijme len identifikator trasy`() {
        begin()
        store.apply(Effect.TrackEnd(5_000, TrackKind.WALK, "still"))
        val outside = File(tmp.root.parentFile, "x.track").apply { writeText("a") }
        store.delete("../x")
        assertTrue(outside.exists())
        outside.delete()
        store.delete(file().nameWithoutExtension)
        assertEquals(0, tmp.root.listFiles()!!.size)
    }
}
