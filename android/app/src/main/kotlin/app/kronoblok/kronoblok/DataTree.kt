package app.kronoblok.kronoblok

import android.content.ContentResolver
import android.net.Uri
import android.provider.DocumentsContract
import java.io.File
import java.util.UUID

class DataChanged : Exception("The file changed outside the app. Reload before saving.")

/**
 * [bytes] as text. Anything that is not UTF-8 throws a [java.nio.charset.CharacterCodingException]: reading it with
 * replacement characters would let the next save write those over the original.
 */
fun decode(bytes: ByteArray): String = Charsets.UTF_8.newDecoder().decode(java.nio.ByteBuffer.wrap(bytes)).toString()

/** Files inside the chosen data folder: a document tree on Android, or a plain folder. Shared by the app and the widget. */
class DataTree(private val resolver: ContentResolver) {
    data class Document(val name: String, val uri: Uri, val directory: Boolean)

    fun components(path: String): List<String> {
        if (path.isEmpty()) return emptyList()
        require(!path.contains('\\') && !path.contains(':')) { "Invalid data path" }
        return path.split('/').also { parts -> require(parts.none { it.isEmpty() || it == "." || it == ".." }) }
    }

    fun read(uri: Uri): String = decode(requireNotNull(resolver.openInputStream(uri)).use { it.readBytes() })

    fun children(tree: Uri, parent: Uri): List<Document> {
        val uri = DocumentsContract.buildChildDocumentsUriUsingTree(tree, DocumentsContract.getDocumentId(parent))
        val projection = arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME, DocumentsContract.Document.COLUMN_MIME_TYPE)
        val result = mutableListOf<Document>()
        requireNotNull(resolver.query(uri, projection, null, null, null)).use { cursor ->
            while (cursor.moveToNext()) {
                val name = cursor.getString(1)
                check(result.none { it.name == name }) { "Duplicate document $name" }
                result.add(Document(name, DocumentsContract.buildDocumentUriUsingTree(tree, cursor.getString(0)),
                    cursor.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR))
            }
        }
        return result
    }

    fun root(tree: Uri): Uri = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))

    fun resolveDirectory(tree: Uri, root: Uri, parts: List<String>, create: Boolean): Uri? {
        var parent = root
        for (part in parts) {
            val found = children(tree, parent).find { it.name == part }
            if (found != null) { check(found.directory) { "$part is not a folder" }; parent = found.uri }
            else if (!create) return null
            else parent = requireNotNull(DocumentsContract.createDocument(resolver, parent,
                DocumentsContract.Document.MIME_TYPE_DIR, part))
        }
        return parent
    }

    fun find(tree: Uri, parts: List<String>): Document? {
        require(parts.isNotEmpty())
        val folder = resolveDirectory(tree, root(tree), parts.dropLast(1), false)
        return folder?.let { parent -> children(tree, parent).find { it.name == parts.last() } }
    }

    fun write(tree: Uri, folder: Uri, name: String, expected: String?, contents: String) {
        fun current(): Document? = children(tree, folder).find { it.name == name }
        fun compare(document: Document?) {
            if ((document?.let { read(it.uri) }) != expected) throw DataChanged()
        }
        compare(current())
        val temporary = requireNotNull(DocumentsContract.createDocument(resolver, folder,
            "application/octet-stream", ".myapps-${UUID.randomUUID()}.tmp"))
        var backup: Uri? = null
        var published = false
        try {
            requireNotNull(resolver.openOutputStream(temporary, "wt")).bufferedWriter(Charsets.UTF_8).use { it.write(contents) }
            val previous = current()
            compare(previous)
            if (previous != null) backup = requireNotNull(DocumentsContract.renameDocument(resolver,
                previous.uri, ".$name.backup-${UUID.randomUUID()}")) { "Cannot safely replace the data file" }
            requireNotNull(DocumentsContract.renameDocument(resolver, temporary, name)) { "Cannot publish the data file" }
            published = true
        } finally {
            if (published) {
                backup?.let { try { DocumentsContract.deleteDocument(resolver, it) } catch (_: Exception) {} }
            } else {
                try { DocumentsContract.deleteDocument(resolver, temporary) } catch (_: Exception) {}
                backup?.let { DocumentsContract.renameDocument(resolver, it, name) }
            }
        }
    }

    /** Reads [path] inside [location], a tree URI or a folder path. Null when it is missing. */
    fun readFile(location: String, path: String): String? {
        val parts = components(path)
        if (!location.startsWith("content:")) {
            val file = File(location, parts.joinToString(File.separator))
            return if (file.isFile) decode(file.readBytes()) else null
        }
        val document = find(Uri.parse(location), parts)
        return if (document == null || document.directory) null else read(document.uri)
    }

    /** The bytes of [path] inside [location], a tree URI or a folder path. Null when it is missing. */
    fun readBytes(location: String, path: String): ByteArray? {
        val parts = components(path)
        if (!location.startsWith("content:")) {
            val file = File(location, parts.joinToString(File.separator))
            return if (file.isFile) file.readBytes() else null
        }
        val document = find(Uri.parse(location), parts)
        return if (document == null || document.directory) null
            else requireNotNull(resolver.openInputStream(document.uri)).use { it.readBytes() }
    }

    /** Saves a new file. One that is already there is never replaced. */
    fun createBytes(tree: Uri, path: String, bytes: ByteArray) {
        val parts = components(path)
        require(parts.isNotEmpty())
        val folder = requireNotNull(resolveDirectory(tree, root(tree), parts.dropLast(1), true))
        if (children(tree, folder).any { it.name == parts.last() }) throw DataChanged()
        val temporary = requireNotNull(DocumentsContract.createDocument(resolver, folder,
            "application/octet-stream", ".myapps-${UUID.randomUUID()}.tmp"))
        var published = false
        try {
            requireNotNull(resolver.openOutputStream(temporary, "wt")).use { it.write(bytes) }
            requireNotNull(DocumentsContract.renameDocument(resolver, temporary, parts.last())) { "Cannot save the picture" }
            published = true
        } finally {
            if (!published) try { DocumentsContract.deleteDocument(resolver, temporary) } catch (_: Exception) {}
        }
    }

    /** Replaces [path] only if it still holds [expected]; otherwise throws [DataChanged]. */
    fun writeFile(location: String, path: String, expected: String, contents: String) {
        val parts = components(path)
        require(parts.isNotEmpty())
        if (!location.startsWith("content:")) {
            val file = File(location, parts.joinToString(File.separator))
            if (!file.isFile || decode(file.readBytes()) != expected) throw DataChanged()
            val temporary = File(file.parentFile, ".myapps-${UUID.randomUUID()}.tmp")
            temporary.writeText(contents, Charsets.UTF_8)
            if (!temporary.renameTo(file)) {
                file.writeText(contents, Charsets.UTF_8)
                temporary.delete()
            }
            return
        }
        val tree = Uri.parse(location)
        val folder = resolveDirectory(tree, root(tree), parts.dropLast(1), false) ?: throw DataChanged()
        write(tree, folder, parts.last(), expected, contents)
    }
}
