package app.kronoblok.kronoblok

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private var picker: MethodChannel.Result? = null
    private val files by lazy { DataTree(contentResolver) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.kronoblok/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supportDirectory" -> result.success(filesDir.absolutePath)
                    "widgetConfig" -> {
                        ToolboxWidget.configure(this, call.argument<String>("folder"),
                            call.argument<String>("tasks"), call.argument<String>("media"))
                        result.success(null)
                    }
                    "widgetRefresh" -> { ToolboxWidget.refresh(this); result.success(null) }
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
                            val root = files.root(tree)
                            val response: Any? = when (call.method) {
                                "folderLabel" -> {
                                    val id = DocumentsContract.getTreeDocumentId(tree)
                                    if (id.startsWith("primary:")) "Internal storage/" + id.removePrefix("primary:") else id
                                }
                                "listDirectory" -> {
                                    val path = call.argument<String>("path") ?: ""
                                    val folder = files.resolveDirectory(tree, root, files.components(path), false)
                                    if (folder == null) emptyList<Map<String, Any>>() else files.children(tree, folder).filter { !it.name.startsWith(".") }.map {
                                        mapOf("path" to (if (path.isEmpty()) it.name else "$path/${it.name}"), "directory" to it.directory)
                                    }
                                }
                                "readFile" -> {
                                    val parts = files.components(requireNotNull(call.argument<String>("path")))
                                    require(parts.isNotEmpty())
                                    val folder = files.resolveDirectory(tree, root, parts.dropLast(1), false)
                                    val document = folder?.let { parent -> files.children(tree, parent).find { it.name == parts.last() } }
                                    if (document == null) null else files.read(document.uri)
                                }
                                "removeEntry" -> {
                                    val parts = files.components(requireNotNull(call.argument<String>("path")))
                                    require(parts.isNotEmpty())
                                    val folder = files.resolveDirectory(tree, root, parts.dropLast(1), false)
                                    val document = folder?.let { parent -> files.children(tree, parent).find { it.name == parts.last() } }
                                    if (document != null) {
                                        // Provider folder deletes are recursive, so only remove a folder that is
                                        // already empty, counting hidden entries too.
                                        check(!document.directory || files.children(tree, document.uri).isEmpty()) { "Folder is not empty" }
                                        check(DocumentsContract.deleteDocument(contentResolver, document.uri)) { "Cannot remove ${parts.last()}" }
                                    }
                                    null
                                }
                                else -> {
                                    val parts = files.components(requireNotNull(call.argument<String>("path")))
                                    require(parts.isNotEmpty())
                                    val expected = call.argument<String>("expected")
                                    val contents = requireNotNull(call.argument<String>("contents"))
                                    val folder = files.resolveDirectory(tree, root, parts.dropLast(1), expected == null) ?: throw DataChanged()
                                    files.write(tree, folder, parts.last(), expected, contents)
                                    null
                                }
                            }
                            runOnUiThread { result.success(response) }
                        } catch (e: DataChanged) { runOnUiThread { result.error("CONFLICT", e.message, null) } }
                        catch (e: Exception) { runOnUiThread { result.error("storage", e.message ?: "Data folder unavailable", null) } }
                    }
                    else -> result.notImplemented()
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
