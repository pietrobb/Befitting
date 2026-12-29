package io.github.pietrobb.befitting

import java.time.LocalDate
import java.time.LocalDateTime
import org.junit.Assert.assertEquals
import org.junit.Test

class HealthTest {
    private val day = LocalDate.of(2026, 5, 4)

    @Test
    fun `deň krokov sa začína o štvrtej`() {
        assertEquals(LocalDateTime.of(2026, 5, 4, 4, 0), ShiftedDay.ACTIVE.start(day))
        assertEquals(day, ShiftedDay.ACTIVE.of(LocalDateTime.of(2026, 5, 4, 4, 0)))
        assertEquals(day, ShiftedDay.ACTIVE.of(LocalDateTime.of(2026, 5, 5, 3, 59)))
    }

    @Test
    fun `noc patrí dňu, keď sa človek zobudil`() {
        assertEquals(LocalDateTime.of(2026, 5, 3, 18, 0), ShiftedDay.NIGHT.start(day))
        assertEquals(day, ShiftedDay.NIGHT.of(LocalDateTime.of(2026, 5, 3, 23, 30)))
        assertEquals(day, ShiftedDay.NIGHT.of(LocalDateTime.of(2026, 5, 4, 7, 0)))
    }
}
