package io.github.pietrobb.befitting.tracking

import java.util.concurrent.Executor
import java.util.concurrent.ExecutorService
import java.util.concurrent.TimeUnit

/**
 * Súbory trás na vlastnom vlákne, aby pomalý disk nezdržal obrazovku ani senzory.
 *
 * Vlákno je jediné, takže úlohy idú v poradí, v akom prišli. Výsledky doručí [main], hlavné vlákno.
 */
class TrackWorker(private val store: TrackStore, private val files: ExecutorService, private val main: Executor) {
    private fun <T> ask(job: () -> T, done: (T) -> Unit) = files.execute {
        val result = job()
        main.execute { done(result) }
    }

    fun apply(e: Effect) = files.execute { store.apply(e) }
    fun flush() = files.execute { store.flush() }

    fun resume(done: (Snapshot?) -> Unit) = ask(store::resume, done)
    fun hasOpen(done: (Boolean) -> Unit) = ask(store::hasOpen, done)
    fun decide(id: String, keep: Boolean, done: () -> Unit) = ask({ store.decide(id, keep) }) { done() }
    fun delete(id: String, done: () -> Unit) = ask({ store.delete(id) }) { done() }

    /** Keď je hotové všetko, čo sa zadalo doteraz. */
    fun whenDone(done: () -> Unit) = ask({}) { done() }

    /** Pred koncom služby: chvíľu počká, kým je všetko na disku. */
    fun flushNow() {
        files.submit { store.flush() }.get(2, TimeUnit.SECONDS)
    }
}
