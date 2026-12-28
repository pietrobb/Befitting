package io.github.pietrobb.befitting

import android.content.ContentValues
import android.content.Context
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import java.io.File
import java.io.IOException
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Kópie odfotených jedál v galérii telefónu, v albume Befitting. */
object Gallery {
    /** Od Androidu 10 netreba žiadne povolenie, na starších by bolo nutné povoliť celé úložisko. */
    fun save(context: Context, photo: File) {
        if (Build.VERSION.SDK_INT < 29) throw IOException("Android ${Build.VERSION.RELEASE}")
        val now = Date()
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, "Befitting_" + SimpleDateFormat("yyyyMMdd_HHmmss", Locale.ROOT).format(now) + ".jpg")
            put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
            put(MediaStore.Images.Media.DATE_TAKEN, now.time)
            put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/Befitting")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val images = context.contentResolver
        val uri = images.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: throw IOException("MediaStore")
        try {
            images.openOutputStream(uri)!!.use { o -> photo.inputStream().use { it.copyTo(o) } }
            images.update(uri, ContentValues().apply { put(MediaStore.Images.Media.IS_PENDING, 0) }, null, null)
        } catch (e: Exception) {
            images.delete(uri, null, null) // Prázdna fotka by v galérii len strašila.
            throw e
        }
    }
}
