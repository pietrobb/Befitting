package io.github.pietrobb.befitting

import org.junit.Assert.assertEquals
import org.junit.Test

class FavoritesTest {
    @Test
    fun `obľúbené jedlá prežijú uloženie, aj s odriadkovaním v názve`() {
        val saved = favoritesText(listOf("a-1" to "Vločky,\tmlieko", "b-2" to "Káva\ns mliekom"))
        assertEquals(listOf("a-1" to "Vločky, mlieko", "b-2" to "Káva s mliekom"), favoritesOf(saved))
    }

    @Test
    fun `bez obľúbených jedál je zoznam prázdny`() {
        assertEquals(emptyList<Pair<String, String>>(), favoritesOf(null))
        assertEquals(emptyList<Pair<String, String>>(), favoritesOf(favoritesText(emptyList())))
    }
}
