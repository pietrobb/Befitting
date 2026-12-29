package io.github.pietrobb.befitting

/** Kto prácu robí: Dart otvorenej appky, alebo vlastný Dart bez obrazovky. */
interface Worker {
    /** [done] dostane, či to treba skúsiť znova. */
    fun work(job: String, done: (Boolean) -> Unit)

    /** Zahodí rozrobené a zavrie dáta. */
    fun stop(done: () -> Unit)
    fun destroy()
}

/**
 * Práca ide po jednej a dáta má otvorené vždy len jeden Dart. Otvorená appka si prácu spraví sama, inak vznikne
 * [hidden] a po poslednej práci zanikne. Keby sa nevedel zavrieť, [later] ho po čase ukončí. Všetko beží na hlavnom vlákne.
 */
class WorkQueue(private val hidden: () -> Worker, private val later: (() -> Unit) -> Unit) {
    class Job(val name: String, val finished: (again: Boolean) -> Unit)

    private val waiting = ArrayDeque<Job>()
    private var current: Job? = null
    private var screen: Worker? = null
    private var own: Worker? = null
    private var closing = false
    private val afterClose = mutableListOf<() -> Unit>()

    fun has(name: String) = current?.name == name || waiting.any { it.name == name }

    fun add(job: Job) {
        waiting.add(job)
        next()
    }

    /** Systém prácu zastavil, odpoveď už nečaká. */
    fun cancel(name: String) {
        waiting.removeAll { it.name == name }
        if (current?.name != name) return
        current = null
        if (own != null) close {} else next()
    }

    fun screenOn(worker: Worker) { screen = worker }

    fun screenOff(worker: Worker) {
        if (screen !== worker) return
        screen = null
        if (own == null) end(again = true) // Odpoveď od zaniknutej obrazovky už nepríde.
    }

    /** Appka chce otvoriť dáta, práca bez obrazovky jej musí uvoľniť miesto. */
    fun whenFree(then: () -> Unit) {
        if (own == null) return then()
        val job = current
        current = null
        close {
            job?.finished?.invoke(true)
            then()
        }
    }

    private fun next() {
        if (current != null || closing) return
        val job = waiting.removeFirstOrNull() ?: return
        current = job
        val worker = own ?: screen ?: hidden().also { own = it }
        worker.work(job.name) { again -> if (current === job) end(again) }
    }

    private fun end(again: Boolean) {
        val job = current ?: return
        current = null
        // Kým systém nedostane odpoveď, nechá appku bežať. Dostane ju, až keď sú dáta zavreté.
        if (own != null && waiting.isEmpty()) return close { job.finished(again) }
        job.finished(again)
        next()
    }

    private fun close(then: () -> Unit) {
        afterClose.add(then)
        if (closing) return
        closing = true
        val worker = own!!
        var closed = false
        val end = {
            if (!closed) {
                closed = true
                worker.destroy()
                own = null
                closing = false
                val all = afterClose.toList()
                afterClose.clear()
                all.forEach { it() }
                next()
            }
        }
        later(end)
        worker.stop(end)
    }
}
