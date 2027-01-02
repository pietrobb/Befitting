package io.github.pietrobb.befitting.tracking

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

private const val MIN = 60_000L

/** Simulovaný svet: čas, poloha na vymyslenej priamke a kroky. */
private class Sim(val m: MotionMachine = MotionMachine()) {
    var t = 1_000_000L
    var north = 0.0
    val effects = mutableListOf<Effect>()

    fun add(e: List<Effect>) { effects += e }
    fun fix(accuracy: Float = 5f, atNorth: Double = north) =
        Fix(t, 10.0 + atNorth / 111_195.0, 20.0, accuracy, null, null)

    /** Pohyb danou rýchlosťou a kadenciou; krokomer hlási každých 5 s, GPS každých 5 s. */
    fun move(ms: Long, speed: Double, stepsPerSec: Double, accuracy: Float = 5f, gps: Boolean = true) {
        var carry = 0.0
        val end = t + ms
        while (t < end) {
            t += 5_000
            north += speed * 5
            carry += stepsPerSec * 5
            val n = carry.toInt()
            carry -= n
            if (n > 0) add(m.onSteps(t, n))
            if (gps && m.sensorsWanted) add(m.onFix(fix(accuracy)))
            add(m.onTick(t))
        }
    }

    fun walk(ms: Long) = move(ms, 1.4, 1.8)
    fun still(ms: Long) = move(ms, 0.0, 0.0)
    val end get() = effects.filterIsInstance<Effect.TrackEnd>().singleOrNull()
    val begins get() = effects.filterIsInstance<Effect.TrackBegin>()
}

class MotionMachineTest {
    @Test fun `v pokoji je GPS vypnute a jednotlive kroky nic nespustia`() {
        val s = Sim()
        s.m.onSteps(s.t, 5)
        s.still(10 * MIN)
        assertEquals(State.IDLE, s.m.state)
        assertFalse(s.m.sensorsWanted)
        assertTrue(s.effects.isEmpty())
    }

    @Test fun `hlasenie chodze zapne overenie`() {
        val s = Sim()
        s.add(s.m.onWalkingHint(s.t))
        assertEquals(State.CANDIDATE, s.m.state)
        assertTrue(s.m.sensorsWanted)
        assertTrue(s.begins.isEmpty())
    }

    @Test fun `samotne kroky zapnu overenie aj bez hlasenia systemu`() {
        val s = Sim()
        s.walk(20_000)
        assertEquals(State.CANDIDATE, s.m.state)
    }

    @Test fun `zaznam zacne po 100 m a obsahuje aj body z overovania`() {
        val s = Sim()
        val t0 = s.t
        s.add(s.m.onWalkingHint(t0))
        s.walk(90_000) // 126 m za 90 s, teda skôr než 2 min
        assertEquals(State.RECORDING, s.m.state)
        assertEquals(t0, s.begins.single().startMs)
        val first = s.effects.filterIsInstance<Effect.TrackPoint>().first()
        assertEquals(t0 + 5_000, first.fix.timeMs)
    }

    @Test fun `zaznam zacne po 2 minutach aj bez vzdialenosti`() {
        val s = Sim()
        s.add(s.m.onWalkingHint(s.t))
        s.move(115_000, 0.0, 1.5)
        assertEquals(State.CANDIDATE, s.m.state)
        s.move(10_000, 0.0, 1.5)
        assertEquals(State.RECORDING, s.m.state)
    }

    @Test fun `po minute chodze a zastaveni sa zaznam nezacne`() {
        val s = Sim()
        s.add(s.m.onWalkingHint(s.t))
        s.move(70_000, 0.0, 1.5)
        s.still(70_000)
        assertEquals(State.IDLE, s.m.state)
        assertTrue(s.begins.isEmpty())
    }

    @Test fun `plany poplach sa vrati do pokoja bez zaznamu`() {
        val s = Sim()
        s.add(s.m.onWalkingHint(s.t))
        s.walk(20_000)
        s.still(70_000)
        assertEquals(State.IDLE, s.m.state)
        assertFalse(s.m.sensorsWanted)
        assertTrue(s.begins.isEmpty())
    }

    @Test fun `po planom poplachu sa chodza znova rozpozna z krokov`() {
        val s = Sim()
        s.add(s.m.onWalkingHint(s.t))
        s.walk(20_000)
        s.still(2 * MIN)
        assertEquals(State.IDLE, s.m.state)
        s.walk(3 * MIN)
        assertEquals(State.RECORDING, s.m.state)
    }

    @Test fun `po 5 min bez pohybu pauza a GPS vypnute`() {
        val s = Sim()
        s.walk(10 * MIN)
        s.still(5 * MIN - 10_000)
        assertEquals(State.RECORDING, s.m.state)
        s.still(20_000)
        assertEquals(State.PAUSED, s.m.state)
        assertFalse(s.m.sensorsWanted)
    }

    @Test fun `z pauzy pokracuje ten isty zaznam`() {
        val s = Sim()
        s.walk(10 * MIN)
        s.still(7 * MIN)
        s.walk(MIN)
        assertEquals(State.RECORDING, s.m.state)
        assertTrue(s.m.sensorsWanted)
        assertEquals(1, s.begins.size)
        assertNull(s.end)
    }

    @Test fun `po 10 min bez pohybu sa trasa ulozi s koncom pri poslednom kroku`() {
        val s = Sim()
        s.walk(12 * MIN)
        val lastStep = s.t
        s.still(11 * MIN)
        assertEquals(State.IDLE, s.m.state)
        assertEquals(TrackKind.WALK, s.end!!.kind)
        assertEquals(lastStep, s.end!!.endMs)
    }

    @Test fun `oneskoreny tik ukonci zaznam aj bez medzistavu pauzy`() {
        val s = Sim()
        s.walk(12 * MIN)
        s.t += 30 * MIN
        s.add(s.m.onTick(s.t))
        assertEquals(State.IDLE, s.m.state)
        assertNotNull(s.end)
    }

    @Test fun `beh sa zaznamena`() {
        val s = Sim()
        s.move(12 * MIN, 5.0, 2.9)
        s.still(11 * MIN)
        assertEquals(TrackKind.WALK, s.end!!.kind)
    }

    @Test fun `jazda autom nie je chodza ani po mylnom hlaseni`() {
        val s = Sim()
        s.add(s.m.onWalkingHint(s.t))
        s.move(20 * MIN, 14.0, 0.0)
        assertEquals(State.IDLE, s.m.state)
        assertTrue(s.begins.isEmpty())
    }

    @Test fun `autobus s obcasnymi falosnymi krokmi nie je chodza`() {
        val s = Sim()
        s.move(20 * MIN, 8.0, 0.8)
        assertTrue(s.begins.isEmpty())
    }

    /** Tam a späť po 20 s ako pri odhŕňaní snehu, vzdušnou čiarou sa za minútu nikam nedostane. */
    private fun Sim.plow(ms: Long, speed: Double = 2.4) =
        repeat((ms / 20_000).toInt()) { i -> move(20_000, if (i % 2 == 0) speed else -speed, 0.7) }

    @Test fun `pluhovanie tam a spat nie je chodza, aj ked otrasy robia kroky`() {
        val s = Sim()
        s.plow(20 * MIN)
        assertTrue(s.begins.isEmpty())
    }

    @Test fun `pluhovanie po chodzi zaznam ukonci`() {
        val s = Sim()
        s.walk(5 * MIN)
        val plow = s.t
        s.plow(5 * MIN)
        assertEquals("vehicle", s.end!!.reason)
        assertTrue(s.end!!.endMs - plow in -MIN..MIN)
        assertEquals(1, s.begins.size)
    }

    @Test fun `svizna chodza a beh tam a spat ostanu zaznamom`() {
        for ((speed, steps) in listOf(1.9 to 2.1, 3.0 to 2.7, 5.0 to 2.9)) {
            val s = Sim()
            repeat(30) { i -> s.move(20_000, if (i % 2 == 0) speed else -speed, steps) }
            assertEquals(State.RECORDING, s.m.state)
            assertNull(s.end)
        }
    }

    @Test fun `bicykel nie je chodza`() {
        val s = Sim()
        s.move(20 * MIN, 5.0, 1.0)
        assertTrue(s.begins.isEmpty())
    }

    @Test fun `chodza k autu sa ulozi a jazda sa odreze`() {
        val s = Sim()
        s.walk(12 * MIN)
        val lastStep = s.t
        s.move(5 * MIN, 14.0, 0.0)
        assertEquals("vehicle", s.end!!.reason)
        assertEquals(lastStep, s.end!!.endMs)
        assertEquals(TrackKind.WALK, s.end!!.kind)
        assertEquals(State.IDLE, s.m.state)
    }

    @Test fun `hlasenie vozidla pocas skutocnej chodze zaznam neukonci`() {
        val s = Sim()
        s.walk(5 * MIN)
        s.add(s.m.onVehicleHint(s.t))
        assertEquals(State.RECORDING, s.m.state)
    }

    @Test fun `hlasenie vozidla bez krokov zaznam ukonci`() {
        val s = Sim()
        s.walk(5 * MIN)
        s.still(MIN)
        s.add(s.m.onVehicleHint(s.t))
        assertNotNull(s.end)
    }

    @Test fun `jednorazovy skok GPS zaznam neukonci`() {
        val s = Sim()
        s.walk(5 * MIN)
        s.t += 5_000
        s.add(s.m.onFix(s.fix(atNorth = s.north + 900)))
        s.walk(5 * MIN)
        assertEquals(State.RECORDING, s.m.state)
        assertNull(s.end)
    }

    @Test fun `10 min po dome je pohyb doma bez trasy`() {
        val s = Sim()
        repeat(60) { i -> s.move(10_000, if (i % 2 == 0) 0.8 else -0.8, 1.5, accuracy = 20f) }
        s.still(11 * MIN)
        assertEquals(TrackKind.INDOOR, s.end!!.kind)
    }

    @Test fun `nepresne body a kratky skok neurobia z pohybu doma prechadzku`() {
        val s = Sim()
        s.move(5 * MIN, 0.0, 1.5, accuracy = 20f)
        repeat(20) { s.t += 5_000; s.add(s.m.onFix(s.fix(accuracy = 80f, atNorth = 300.0))) }
        repeat(2) { s.t += 5_000; s.add(s.m.onFix(s.fix(accuracy = 20f, atNorth = 70.0))) }
        s.move(5 * MIN, 0.0, 1.5, accuracy = 20f)
        s.still(11 * MIN)
        assertEquals(TrackKind.INDOOR, s.end!!.kind)
    }

    @Test fun `vzdialenost prejdena az autom nerobi z pohybu doma prechadzku`() {
        val s = Sim()
        s.move(4 * MIN, 0.0, 1.5)
        s.move(5 * MIN, 14.0, 0.0)
        assertEquals(TrackKind.INDOOR, s.end!!.kind)
    }

    @Test fun `idem von zaznamenava hned`() {
        val s = Sim()
        s.add(s.m.onManualStart(s.t))
        assertEquals(State.RECORDING, s.m.state)
        assertTrue(s.begins.single().manual)
    }

    @Test fun `idem von bez opustenia domu sa pred zahodenim pyta`() {
        val s = Sim()
        s.add(s.m.onManualStart(s.t))
        s.move(5 * MIN, 0.0, 1.5)
        s.still(11 * MIN)
        assertEquals(TrackKind.ASK, s.end!!.kind)
    }

    @Test fun `rucne ukoncenie`() {
        val s = Sim()
        s.add(s.m.onManualStart(s.t))
        s.walk(5 * MIN)
        s.add(s.m.onManualStop(s.t))
        assertEquals("user", s.end!!.reason)
        assertEquals(s.t, s.end!!.endMs)
        assertEquals(TrackKind.WALK, s.end!!.kind)
    }

    private fun ride(sport: Sport, m: MotionMachine = MotionMachine()) = Sim(m).apply { add(m.onManualStart(t, sport)) }

    @Test fun `zvoleny bicykel sa zaznamena cely aj bez krokov`() {
        val s = ride(Sport.BIKE)
        s.move(30 * MIN, 7.0, 0.0)
        assertEquals(State.RECORDING, s.m.state)
        s.add(s.m.onVehicleHint(s.t))
        assertEquals(State.RECORDING, s.m.state)
        val stop = s.t
        s.still(12 * MIN)
        assertEquals(Sport.BIKE, s.begins.single().sport)
        assertEquals("still", s.end!!.reason)
        assertEquals(TrackKind.WALK, s.end!!.kind)
        assertTrue(s.end!!.endMs - stop in 0..MIN)
    }

    @Test fun `jazda po pauze pokracuje v tom istom zazname`() {
        val s = ride(Sport.SCOOTER)
        s.move(5 * MIN, 4.0, 0.0)
        s.still(8 * MIN)
        assertEquals(State.PAUSED, s.m.state)
        assertTrue(s.m.sensorsWanted)
        s.move(2 * MIN, 4.0, 0.0)
        assertEquals(State.RECORDING, s.m.state)
        assertNull(s.end)
    }

    @Test fun `bicykel sa ukonci sam aj v telefone bez krokomera`() {
        val s = ride(Sport.BIKE, MotionMachine(hasSteps = false))
        s.move(5 * MIN, 5.0, 0.0)
        s.still(12 * MIN)
        assertNotNull(s.end)
    }

    @Test fun `rychla jazda autom zaznam bicykla ukonci`() {
        val s = ride(Sport.BIKE)
        s.move(10 * MIN, 6.0, 0.0)
        val car = s.t
        s.move(5 * MIN, 30.0, 0.0)
        assertEquals("vehicle", s.end!!.reason)
        assertTrue(s.end!!.endMs - car in -MIN..MIN)
    }

    @Test fun `skakanie GPS zaznam bicykla nepredlzi`() {
        val s = ride(Sport.BIKE)
        s.move(5 * MIN, 5.0, 0.0)
        repeat(12) { s.still(MIN); s.add(s.m.onFix(s.fix(20f, atNorth = s.north + 80))) }
        assertNotNull(s.end)
    }

    @Test fun `po bicykli sa chodza zas pozna z krokov`() {
        val s = ride(Sport.BIKE)
        s.move(5 * MIN, 5.0, 0.0)
        s.add(s.m.onManualStop(s.t))
        s.walk(3 * MIN)
        assertEquals(listOf(Sport.BIKE, Sport.WALK), s.begins.map { it.sport })
    }

    @Test fun `bez senzora krokov rucny zaznam sam neskonci`() {
        val s = Sim(MotionMachine(hasSteps = false))
        s.add(s.m.onManualStart(s.t))
        s.move(30 * MIN, 1.4, 0.0)
        assertEquals(State.RECORDING, s.m.state)
    }

    @Test fun `obnova po pade pokracuje v zazname`() {
        val s = Sim()
        val home = HomeRadius().apply { add(s.fix()); repeat(3) { add(s.fix(atNorth = 200.0).copy(timeMs = s.t - 15 * MIN)) } }
        val snap = Snapshot(startMs = s.t - 20 * MIN, manual = false, home = home, lastMotionMs = s.t - 30_000)
        s.add(s.m.restore(snap, s.t))
        assertEquals(State.RECORDING, s.m.state)
        assertTrue(s.begins.isEmpty())
        s.still(11 * MIN)
        assertEquals(TrackKind.WALK, s.end!!.kind)
    }

    @Test fun `obnova po dlhom vypadku zaznam uzavrie`() {
        val s = Sim()
        val last = s.t - 60 * MIN
        s.add(s.m.restore(Snapshot(last - 20 * MIN, false, HomeRadius(), last), s.t))
        assertEquals(State.IDLE, s.m.state)
        assertEquals(last, s.end!!.endMs)
        assertEquals(TrackKind.UNPLACED, s.end!!.kind)
    }

    /** Chôdza bez GPS, približná poloha príde každých 30 s. */
    private fun Sim.roughWalk(ms: Long, speed: Double, accuracy: Float = 20f) = repeat((ms / 30_000).toInt()) {
        move(30_000, speed, 1.8, gps = false)
        add(m.onRoughFix(fix(accuracy)))
    }

    @Test fun `bez akejkolvek polohy sa netvrdi, ze to bolo doma`() {
        val s = Sim()
        s.move(12 * MIN, 1.4, 1.8, gps = false)
        s.still(11 * MIN)
        assertEquals(TrackKind.UNPLACED, s.end!!.kind)
    }

    @Test fun `poloha len z Wi-Fi na jednom mieste je pohyb doma`() {
        val s = Sim()
        s.roughWalk(12 * MIN, 0.0)
        s.still(11 * MIN)
        assertEquals(TrackKind.INDOOR, s.end!!.kind)
    }

    @Test fun `prechadzka s polohou len zo sieti je pohyb bez GPS, nie trasa`() {
        val s = Sim()
        s.roughWalk(12 * MIN, 1.4)
        s.still(11 * MIN)
        assertEquals(TrackKind.UNPLACED, s.end!!.kind)
        assertTrue(s.effects.none { it is Effect.TrackPoint && it.fix.accuracyM == 20f })
    }

    @Test fun `zaciatok z Wi-Fi odhali odchod, aj ked GPS chyti az na ulici`() {
        val s = Sim()
        s.roughWalk(3 * MIN, 0.0)
        s.move(90_000, 1.4, 1.8, gps = false)
        s.move(30_000, 0.0, 1.8) // Ďalej sa už od miesta, kde GPS chytilo, nevzdiali.
        s.still(11 * MIN)
        assertEquals(TrackKind.WALK, s.end!!.kind)
    }

    @Test fun `nepresna Wi-Fi poloha doma neurobi prechadzku`() {
        val s = Sim()
        s.roughWalk(3 * MIN, 0.0, accuracy = 40f)
        s.north += 60 // GPS ukazuje inde, ale v rámci odchýlky Wi-Fi.
        s.move(5 * MIN, 0.0, 1.5, accuracy = 20f)
        s.still(11 * MIN)
        assertEquals(TrackKind.INDOOR, s.end!!.kind)
    }

    @Test fun `presťahovany router so starou adresou neurobi prechadzku`() {
        val s = Sim()
        s.move(20_000, 0.0, 1.8, gps = false)
        s.add(s.m.onRoughFix(s.fix(20f, atNorth = 40_000.0)))
        s.move(8 * MIN, 0.0, 1.5)
        s.still(11 * MIN)
        assertEquals(TrackKind.INDOOR, s.end!!.kind)
    }

    @Test fun `stara a hruba poloha zo sieti sa nepouzije`() {
        val s = Sim()
        s.move(20_000, 0.0, 1.8, gps = false)
        assertEquals(State.CANDIDATE, s.m.state)
        val old = s.fix(20f).copy(timeMs = s.t - 10 * MIN)
        s.add(s.m.onRoughFix(old))
        s.add(s.m.onRoughFix(s.fix(800f)))
        s.move(8 * MIN, 0.0, 1.5, gps = false)
        s.still(11 * MIN)
        assertEquals(TrackKind.UNPLACED, s.end!!.kind)
    }

    @Test fun `idem von bez GPS sa nepyta na trasu, ktora nie je`() {
        val s = Sim()
        s.add(s.m.onManualStart(s.t))
        s.roughWalk(5 * MIN, 0.0)
        s.still(11 * MIN)
        assertEquals(TrackKind.UNPLACED, s.end!!.kind)
    }
}
