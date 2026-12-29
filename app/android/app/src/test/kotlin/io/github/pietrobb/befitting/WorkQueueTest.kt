package io.github.pietrobb.befitting

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class WorkQueueTest {
    private val log = mutableListOf<String>()
    private val timers = mutableListOf<() -> Unit>()

    /** Odpovede drží, kým ich test nepustí. */
    private inner class Fake(val name: String) : Worker {
        val done = mutableListOf<(Boolean) -> Unit>()
        var stopped: (() -> Unit)? = null
        override fun work(job: String, done: (Boolean) -> Unit) { log += "$name $job"; this.done += done }
        override fun stop(done: () -> Unit) { log += "$name stop"; stopped = done }
        override fun destroy() { log += "$name koniec" }
    }

    private val hidden = mutableListOf<Fake>()
    private val queue = WorkQueue({ Fake("skryty${hidden.size}").also { hidden += it } }, { timers += it })
    private fun add(name: String) = queue.add(WorkQueue.Job(name) { log += "$name hotovo $it" })
    private fun logged(vararg lines: String) { assertEquals(lines.toList(), log); log.clear() }

    @Test fun `bez obrazovky ide praca po jednej a system dostane odpoved az po zavreti dat`() {
        add("meals"); add("backup")
        logged("skryty0 meals")
        assertTrue(queue.has("backup"))
        hidden[0].done[0](true)
        logged("meals hotovo true", "skryty0 backup")
        hidden[0].done[1](false)
        logged("skryty0 stop")
        hidden[0].stopped!!()
        logged("skryty0 koniec", "backup hotovo false")
        timers.forEach { it() }
        logged()
    }

    @Test fun `otvorena appka pracuje sama a nezavrie sa`() {
        val screen = Fake("obrazovka")
        queue.screenOn(screen)
        add("meals")
        screen.done[0](false)
        logged("obrazovka meals", "meals hotovo false")
        queue.whenFree { log += "volno" }
        logged("volno")
    }

    @Test fun `appka otvorena pocas prace pocka na zavretie a praca sa skusi znova`() {
        add("meals"); add("backup")
        val screen = Fake("obrazovka")
        queue.screenOn(screen)
        queue.whenFree { log += "volno" }
        logged("skryty0 meals", "skryty0 stop")
        hidden[0].done[0](true) // Oneskorená odpoveď už neplatí.
        logged()
        hidden[0].stopped!!()
        logged("skryty0 koniec", "meals hotovo true", "volno", "obrazovka backup")
    }

    @Test fun `zaseknuta praca otvoreniu appky nezabrani`() {
        add("meals")
        queue.whenFree { log += "volno" }
        timers.single()()
        logged("skryty0 meals", "skryty0 stop", "skryty0 koniec", "meals hotovo true", "volno")
        hidden[0].stopped!!()
        logged()
        add("meals")
        logged("skryty1 meals")
    }

    @Test fun `system pracu zastavi bez odpovede a nova pocka na zavretie`() {
        add("meals")
        queue.cancel("meals")
        add("backup")
        logged("skryty0 meals", "skryty0 stop")
        hidden[0].stopped!!()
        logged("skryty0 koniec", "skryty1 backup")
    }

    @Test fun `zavreta obrazovka pracu vrati systemu`() {
        val old = Fake("stara")
        val new = Fake("nova")
        queue.screenOn(old)
        add("meals")
        queue.screenOff(old)
        logged("stara meals", "meals hotovo true")
        queue.screenOn(new)
        queue.screenOff(old) // Stará aktivita môže zaniknúť až po novej.
        add("backup")
        logged("nova backup")
    }
}
