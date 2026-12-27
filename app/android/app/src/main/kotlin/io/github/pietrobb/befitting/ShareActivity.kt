package io.github.pietrobb.befitting

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.widget.Toast
import androidx.core.content.IntentCompat
import java.io.File
import kotlin.concurrent.thread

/**
 * Prijme text a fotky z inej appky, odloží ich do `files/inbox` a otvorí Befitting.
 *
 * Samostatná aktivita: keby zdieľanie prijímala [MainActivity], v úlohe cudzej appky by vznikla
 * jej druhá kópia s druhým spojením do databázy.
 */
class ShareActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) return finish()
        val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()?.trim().orEmpty().take(MAX_TEXT)
        val photos = when (intent.action) {
            Intent.ACTION_SEND_MULTIPLE ->
                IntentCompat.getParcelableArrayListExtra(intent, Intent.EXTRA_STREAM, Uri::class.java).orEmpty()
            else -> listOfNotNull(IntentCompat.getParcelableExtra(intent, Intent.EXTRA_STREAM, Uri::class.java))
        }.filter { it.scheme == "content" }.take(MAX_PHOTOS)

        // Povolenie čítať fotky platí, len kým táto aktivita žije.
        thread {
            val lost = mutableListOf<Uri>()
            val saved = runCatching { save(text, photos, lost) }.getOrDefault(false)
            runOnUiThread {
                if (saved) {
                    if (lost.isNotEmpty()) {
                        Toast.makeText(this, "Fotku sa nepodarilo prevziať, pridajte ju z galérie.", Toast.LENGTH_LONG).show()
                    }
                    startActivity(packageManager.getLaunchIntentForPackage(packageName))
                } else {
                    Toast.makeText(this, "Toto sa do jedla pridať nedá.", Toast.LENGTH_LONG).show()
                }
                finish()
            }
        }
    }

    /** Priečinok dostane konečné meno až celý, appka tak nikdy neprečíta polovicu. */
    private fun save(text: String, photos: List<Uri>, lost: MutableList<Uri>): Boolean {
        val inbox = File(filesDir, "inbox").apply { mkdirs() }
        val name = System.currentTimeMillis().toString()
        val part = File(inbox, "$name.part").apply { mkdirs() }
        var any = text.isNotEmpty()
        if (any) File(part, "text.txt").writeText(text)
        for ((i, uri) in photos.withIndex()) {
            val copy = File(part, "$i.img")
            runCatching {
                contentResolver.openInputStream(uri)!!.use { from -> copy.outputStream().use { from.copyTo(it) } }
            }.onSuccess { any = true }.onFailure { copy.delete(); lost += uri }
        }
        if (any) return part.renameTo(File(inbox, name))
        part.deleteRecursively()
        return false
    }

    private companion object {
        const val MAX_TEXT = 5000
        const val MAX_PHOTOS = 6
    }
}
