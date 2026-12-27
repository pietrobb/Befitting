package io.github.pietrobb.befitting.tracking

import org.junit.Assert.assertEquals
import org.junit.Test

class RecentStepsTest {
    @Test fun `bezne hlasenie sa nemeni`() = assertEquals(12, TrackingService.recentSteps(12, 5_000, 3_000))

    @Test fun `kroky rozptylene v spanku telefonu nie su chodza`() =
        assertEquals(4, TrackingService.recentSteps(500, 60 * 60_000L, 0))

    @Test fun `suvisla chodza pocas spanku sa rozpozna`() =
        assertEquals(54, TrackingService.recentSteps(1_080, 10 * 60_000L, 0))

    @Test fun `stare kroky dorucene po zobudeni nespustia zaznam`() =
        assertEquals(0, TrackingService.recentSteps(1, 500, 5 * 60_000L))
}
