package app.kronoblok.kronoblok

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.UUID
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private var picker: MethodChannel.Result? = null
    private data class Document(val name: String, val uri: Uri, val directory: Boolean)
    private class Changed : Exception("The file changed outside the app. Reload before saving.")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.kronoblok/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supportDirectory" -> result.success(filesDir.absolutePath)
                    "pickFolder" -> {
                        if (picker != null) result.error("busy", "Folder picker already open", null)
                        else {
                            picker = result
                            try {
                                startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                                        Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or Intent.FLAG_GRANT_PREFIX_URI_PERMISSION)
                                }, 410)
                            } catch (e: Exception) { picker = null; result.error("picker", e.message, null) }
                        }
                    }
                    "folderLabel", "listDirectory", "readFile", "writeFile", "removeEntry" -> io.execute {
                        try {
                            val tree = Uri.parse(requireNotNull(call.argument<String>("uri")))
                            val root = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
                            val response: Any? = when (call.method) {
                                "folderLabel" -> {
                                    val id = DocumentsContract.getTreeDocumentId(tree)
                                    if (id.startsWith("primary:")) "Internal storage/" + id.removePrefix("primary:") else id
                                }
                                "listDirectory" -> {
                                    val path = call.argument<String>("path") ?: ""
                                    val folder = resolveDirectory(tree, root, components(path), false)
                                    if (folder == null) emptyList<Map<String, Any>>() else children(tree, folder).filter { !it.name.startsWith(".") }.map {
                                        mapOf("path" to (if (path.isEmpty()) it.name else "$path/${it.name}"), "directory" to it.directory)
                                    }
                                }
                                "readFile" -> {
                                    val parts = components(requireNotNull(call.argument<String>("path")))
                                    require(parts.isNotEmpty())
                                    val folder = resolveDirectory(tree, root, parts.dropLast(1), false)
                                    val document = folder?.let { parent -> children(tree, parent).find { it.name == parts.last() } }
                                    if (document == null) null else read(document.uri)
                                }
                                "removeEntry" -> {
                                    val parts = components(requireNotNull(call.argument<String>("path")))
                                    require(parts.isNotEmpty())
                                    val folder = resolveDirectory(tree, root, parts.dropLast(1), false)
                                    val document = folder?.let { parent -> children(tree, parent).find { it.name == parts.last() } }
                                    if (document != null) {
                                        // Provider folder deletes are recursive, so only remove a folder that is
                                        // already empty, counting hidden entries too.
                                        check(!document.directory || children(tree, document.uri).isEmpty()) { "Folder is not empty" }
                                        check(DocumentsContract.deleteDocument(contentResolver, document.uri)) { "Cannot remove ${parts.last()}" }
                                    }
                                    null
                                }
                                else -> {
                                    val parts = components(requireNotNull(call.argument<String>("path")))
                                    require(parts.isNotEmpty())
                                    val expected = call.argument<String>("expected")
                                    val contents = requireNotNull(call.argument<String>("contents"))
                                    val folder = resolveDirectory(tree, root, parts.dropLast(1), expected == null) ?: throw Changed()
                                    write(tree, folder, parts.last(), expected, contents)
                                    null
                                }
                            }
                            runOnUiThread { result.success(response) }
                        } catch (e: Changed) { runOnUiThread { result.error("CONFLICT", e.message, null) } }
                        catch (e: Exception) { runOnUiThread { result.error("storage", e.message ?: "Data folder unavailable", null) } }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun components(path: String): List<String> {
        if (path.isEmpty()) return emptyList()
        require(!path.contains('\\') && !path.contains(':')) { "Invalid data path" }
        return path.split('/').also { parts -> require(parts.none { it.isEmpty() || it == "." || it == ".." }) }
    }

    private fun read(uri: Uri): String = requireNotNull(contentResolver.openInputStream(uri))
        .bufferedReader(Charsets.UTF_8).use { it.readText() }

    private fun children(tree: Uri, parent: Uri): List<Document> {
        val uri = DocumentsContract.buildChildDocumentsUriUsingTree(tree, DocumentsContract.getDocumentId(parent))
        val projection = arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME, DocumentsContract.Document.COLUMN_MIME_TYPE)
        val result = mutableListOf<Document>()
        requireNotNull(contentResolver.query(uri, projection, null, null, null)).use { cursor ->
            while (cursor.moveToNext()) {
                val name = cursor.getString(1)
                check(result.none { it.name == name }) { "Duplicate document $name" }
                result.add(Document(name, DocumentsContract.buildDocumentUriUsingTree(tree, cursor.getString(0)),
                    cursor.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR))
            }
        }
        return result
    }

    private fun resolveDirectory(tree: Uri, root: Uri, parts: List<String>, create: Boolean): Uri? {
        var parent = root
        for (part in parts) {
            val found = children(tree, parent).find { it.name == part }
            if (found != null) { check(found.directory) { "$part is not a folder" }; parent = found.uri }
            else if (!create) return null
            else parent = requireNotNull(DocumentsContract.createDocument(contentResolver, parent,
                DocumentsContract.Document.MIME_TYPE_DIR, part))
        }
        return parent
    }

    private fun write(tree: Uri, folder: Uri, name: String, expected: String?, contents: String) {
        fun current(): Document? = children(tree, folder).find { it.name == name }
        fun compare(document: Document?) {
            if ((document?.let { read(it.uri) }) != expected) throw Changed()
        }
        compare(current())
        val temporary = requireNotNull(DocumentsContract.createDocument(contentResolver, folder,
            "application/octet-stream", ".myapps-${UUID.randomUUID()}.tmp"))
        var backup: Uri? = null
        var published = false
        try {
            requireNotNull(contentResolver.openOutputStream(temporary, "wt")).bufferedWriter(Charsets.UTF_8).use { it.write(contents) }
            val previous = current()
            compare(previous)
            if (previous != null) backup = requireNotNull(DocumentsContract.renameDocument(contentResolver,
                previous.uri, ".$name.backup-${UUID.randomUUID()}")) { "Cannot safely replace the data file" }
            requireNotNull(DocumentsContract.renameDocument(contentResolver, temporary, name)) { "Cannot publish the data file" }
            published = true
        } finally {
            if (published) {
                backup?.let { try { DocumentsContract.deleteDocument(contentResolver, it) } catch (_: Exception) {} }
            } else {
                try { DocumentsContract.deleteDocument(contentResolver, temporary) } catch (_: Exception) {}
                backup?.let { DocumentsContract.renameDocument(contentResolver, it, name) }
            }
        }
    }

    @Deprecated("Uses FlutterActivity's activity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 410) return
        val result = picker ?: return
        picker = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) { result.success(null); return }
        try {
            contentResolver.takePersistableUriPermission(uri, data.flags and
                (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION))
            result.success(uri.toString())
        } catch (e: Exception) { result.error("permission", e.message, null) }
    }

    override fun onDestroy() { io.shutdown(); super.onDestroy() }
}
