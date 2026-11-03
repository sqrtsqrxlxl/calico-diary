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
    private val eventName = Regex("^evt-[a-f0-9]{32}\\.json$")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.kronoblok/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supportDirectory" -> result.success(filesDir.absolutePath)
                    "pickFolder" -> {
                        if (picker != null) {
                            result.error("busy", "Folder picker already open", null)
                        } else {
                            picker = result
                            try {
                                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                                        Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                                        Intent.FLAG_GRANT_PREFIX_URI_PERMISSION)
                                }
                                startActivityForResult(intent, 410)
                            } catch (e: Exception) {
                                picker = null
                                result.error("picker", e.message, null)
                            }
                        }
                    }
                    "readEvents", "writeEvent" -> io.execute {
                        try {
                            val tree = Uri.parse(requireNotNull(call.argument<String>("uri")))
                            val root = DocumentsContract.buildDocumentUriUsingTree(tree,
                                DocumentsContract.getTreeDocumentId(tree))
                            val events = child(tree, root, "events")
                            if (call.method == "readEvents") {
                                val files = mutableMapOf<String, String>()
                                if (events != null) {
                                    for ((name, uri) in children(tree, events)) {
                                        if (eventName.matches(name)) files[name] = read(uri)
                                    }
                                }
                                runOnUiThread { result.success(files) }
                            } else {
                                val name = requireNotNull(call.argument<String>("name"))
                                val contents = requireNotNull(call.argument<String>("contents"))
                                require(eventName.matches(name)) { "Invalid event filename" }
                                val folder = events ?: requireNotNull(DocumentsContract.createDocument(
                                    contentResolver, root, DocumentsContract.Document.MIME_TYPE_DIR, "events"))
                                val existing = child(tree, folder, name)
                                if (existing != null) {
                                    check(read(existing) == contents) { "Conflicting event $name" }
                                } else {
                                    val temp = requireNotNull(DocumentsContract.createDocument(contentResolver,
                                        folder, "application/octet-stream", ".${UUID.randomUUID()}.tmp"))
                                    var complete = false
                                    try {
                                        requireNotNull(contentResolver.openOutputStream(temp, "wt"))
                                            .bufferedWriter(Charsets.UTF_8).use { it.write(contents) }
                                        requireNotNull(DocumentsContract.renameDocument(contentResolver, temp, name)) {
                                            "This folder provider does not support atomic file publishing"
                                        }
                                        complete = true
                                    } finally {
                                        if (!complete) DocumentsContract.deleteDocument(contentResolver, temp)
                                    }
                                }
                                runOnUiThread { result.success(null) }
                            }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("storage", e.message ?: "Folder unavailable", null) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun read(uri: Uri): String = requireNotNull(contentResolver.openInputStream(uri))
        .bufferedReader(Charsets.UTF_8).use { it.readText() }

    private fun children(tree: Uri, parent: Uri): Map<String, Uri> {
        val uri = DocumentsContract.buildChildDocumentsUriUsingTree(tree,
            DocumentsContract.getDocumentId(parent))
        val projection = arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME)
        val result = mutableMapOf<String, Uri>()
        requireNotNull(contentResolver.query(uri, projection, null, null, null)).use { cursor ->
            while (cursor.moveToNext()) {
                val name = cursor.getString(1)
                check(!result.containsKey(name)) { "Duplicate document $name" }
                result[name] = DocumentsContract.buildDocumentUriUsingTree(tree, cursor.getString(0))
            }
        }
        return result
    }

    private fun child(tree: Uri, parent: Uri, name: String): Uri? = children(tree, parent)[name]

    @Deprecated("Uses FlutterActivity's activity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 410) return
        val result = picker ?: return
        picker = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            val permissions = data.flags and (Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            contentResolver.takePersistableUriPermission(uri, permissions)
            result.success(uri.toString())
        } catch (e: Exception) {
            result.error("permission", e.message, null)
        }
    }

    override fun onDestroy() {
        io.shutdown()
        super.onDestroy()
    }
}
