package io.github.pietrobb.befitting

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import java.io.File
import java.io.IOException

/** Priečinok na týždenné zálohy, ktorý vybral používateľ. Môže byť aj v cloude alebo na karte. */
class BackupFolder(private val context: Context, private val tree: Uri) {
    private val resolver = context.contentResolver
    private val root = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))

    fun keep() = resolver.takePersistableUriPermission(
        tree,
        Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
    )

    fun name(): String =
        resolver.query(root, arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null } ?: context.text(R.string.folder_chosen)

    /** Uloží zálohu a až po úspechu zmaže staré, najnovšie [KEEP] zostanú. Cudzích súborov sa nedotkne. */
    fun save(file: File) {
        val made = DocumentsContract.createDocument(resolver, root, "application/zip", file.name)
            ?: throw IOException("Priečinok nie je dostupný")
        try {
            val written = resolver.openOutputStream(made, "w")!!.use { o -> file.inputStream().use { it.copyTo(o) } }
            if (written != file.length()) throw IOException("Záloha sa nezapísala celá")
        } catch (e: Exception) {
            runCatching { DocumentsContract.deleteDocument(resolver, made) }
            throw e
        }
        ours().sortedByDescending { it.first }.drop(KEEP).forEach { (_, uri) ->
            runCatching { DocumentsContract.deleteDocument(resolver, uri) }
        }
    }

    /** Názov s dátumom sa dá zoradiť podľa abecedy. */
    private fun ours(): List<Pair<String, Uri>> {
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
        val columns = arrayOf(Document.COLUMN_DISPLAY_NAME, Document.COLUMN_DOCUMENT_ID)
        return resolver.query(children, columns, null, null, null)?.use { c ->
            generateSequence { if (c.moveToNext()) c.getString(0) to c.getString(1) else null }
                .filter { NAME.matches(it.first) }
                .map { it.first to DocumentsContract.buildDocumentUriUsingTree(tree, it.second) }
                .toList()
        }.orEmpty()
    }

    private companion object {
        const val KEEP = 4
        val NAME = Regex("""befitting-tyzdenna-\d{4}-\d{2}-\d{2}.*\.zip""")
    }
}
