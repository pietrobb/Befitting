package io.github.pietrobb.befitting.tracking

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class HeartRateTest {
    private fun rate(vararg bytes: Int) = heartRate(ByteArray(bytes.size) { bytes[it].toByte() })

    @Test fun `jeden aj dva bajty`() {
        assertEquals(72, rate(0x00, 72))
        assertEquals(180, rate(0x10, 180, 0x20, 0x03)) // Za tepom nasleduje čas medzi údermi.
        assertEquals(130, rate(0x01, 130, 0))
    }

    @Test fun `snimac mimo tela nehlasi tep`() {
        assertNull(rate(0x04, 72))
        assertEquals(72, rate(0x06, 72))
        assertNull(rate(0x00, 0))
    }

    @Test fun `neuplna alebo nezmyselna sprava`() {
        assertNull(rate())
        assertNull(rate(0x00))
        assertNull(rate(0x01, 72))
        assertNull(rate(0x01, 72, 3))
    }

    @Test fun `tep patri len k beziacemu zaznamu`() {
        val m = MotionMachine()
        assertTrue(m.onHeart(1_000, 90).isEmpty())
        m.onManualStart(2_000)
        assertEquals(listOf(Effect.TrackHeart(3_000, 90)), m.onHeart(3_000, 90))
    }
}
