package io.github.pietrobb.befitting

import io.github.pietrobb.befitting.Reminder.CLOSE
import io.github.pietrobb.befitting.Reminder.CONFIRM
import io.github.pietrobb.befitting.Reminder.WEIGH
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ReminderTest {
    private fun at(alarm: Reminder, on: Set<Reminder>, done: Set<Reminder> = emptySet()) =
        reminderAt(alarm, on::contains, done::contains)

    @Test
    fun `splnená pripomienka sa neukáže`() {
        assertEquals(WEIGH, at(WEIGH, setOf(WEIGH)))
        assertNull(at(WEIGH, setOf(WEIGH), setOf(WEIGH)))
        assertEquals(CONFIRM, at(CONFIRM, setOf(CONFIRM)))
        assertNull(at(CONFIRM, setOf(CONFIRM), setOf(CONFIRM)))
    }

    @Test
    fun `večer príde najviac jedna pripomienka`() {
        val both = setOf(CLOSE, CONFIRM)
        assertNull(at(CONFIRM, both))
        assertEquals(CONFIRM, at(CLOSE, both))
        assertEquals(CONFIRM, at(CLOSE, both, setOf(CLOSE)))
        assertEquals(CLOSE, at(CLOSE, both, setOf(CONFIRM)))
        assertNull(at(CLOSE, both, both))
    }

    @Test
    fun `vypnuté nepotvrdené jedlá sa pri uzavretí dňa nespomenú`() = assertEquals(CLOSE, at(CLOSE, setOf(CLOSE)))
}
