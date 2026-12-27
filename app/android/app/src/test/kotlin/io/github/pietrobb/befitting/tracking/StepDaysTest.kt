package io.github.pietrobb.befitting.tracking

import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Test

class StepDaysTest {
    private val zone = ZoneId.of("Europe/Bratislava")
    private val steps = StepDays()

    private fun at(day: Int, hour: Int, min: Int = 0) =
        LocalDateTime.of(2026, 12, day, hour, min).atZone(zone).toInstant().toEpochMilli()

    private fun add(total: Long, t: Long) = steps.add(total, t, zone)
    private fun on(day: Int) = steps.days[LocalDate.of(2026, 12, day)] ?: 0

    @Test fun `prve hlasenie je len vychodisko`() {
        add(2_852_174, at(27, 10))
        assertEquals(0, on(27))
    }

    @Test fun `par krokov do kuchyne sa zarata hned`() {
        add(1_000, at(27, 10))
        add(1_008, at(27, 10, 1))
        add(1_015, at(27, 10, 1))
        assertEquals(15, on(27))
    }

    @Test fun `opakovane hlasenie nic nezdvoji`() {
        add(1_000, at(27, 10))
        repeat(3) { add(1_100, at(27, 11)) }
        assertEquals(100, on(27))
    }

    @Test fun `kroky pocas vypnutej sluzby sa doplnia`() {
        add(1_000, at(27, 10))
        val restored = StepDays(steps.lastTotal, steps.lastMs, steps.days)
        restored.add(1_500, at(27, 15), zone)
        assertEquals(500, restored.days[LocalDate.of(2026, 12, 27)])
    }

    @Test fun `po restarte telefonu sa pokracuje`() {
        add(1_000, at(27, 10))
        add(1_200, at(27, 11))
        add(50, at(27, 12))
        assertEquals(250, on(27))
    }

    @Test fun `den sa konci o stvrtej rano`() {
        add(1_000, at(27, 23))
        add(1_300, at(28, 1))
        add(1_310, at(28, 8))
        assertEquals(300 + 4, on(27))
        assertEquals(6, on(28))
    }

    @Test fun `po dlhej medzere dostane dnesok len svoj podiel`() {
        add(1_000, at(20, 12))
        add(8_200, at(26, 12)) // 8 zo 144 hodín
        assertEquals(400, on(26))
        assertEquals(0, on(20))
    }
}
