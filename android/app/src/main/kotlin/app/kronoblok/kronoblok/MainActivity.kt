package app.kronoblok.kronoblok

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private var picker: MethodChannel.Result? = null
    private var imagePicker: MethodChannel.Result? = null
    private var permission: MethodChannel.Result? = null
    private val files by lazy { DataTree(contentResolver) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ChronoReminder.restore(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.kronoblok/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supportDirectory" -> result.success(filesDir.absolutePath)
                    "widgetConfig" -> {
                        ToolboxWidget.configure(this, call.argument<String>("folder"),
                            call.argument<String>("tasks"), call.argument<String>("media"),
                            call.argument<String>("daymark"), call.argument<String>("meigen"))
                        result.success(null)
                    }
                    "weekendConfig" -> {
                        WeekendOutbox.enable(this, call.arguments as Boolean)
                        result.success(null)
                    }
                    "setLanguage" -> {
                        Words.choose(this, call.arguments as String?)
                        ChronoReminder.createChannel(this)
                        Widgets.refresh(this)
                        result.success(null)
                    }
                    "widgetRefresh" -> { Widgets.refresh(this); result.success(null) }
                    "reminderStatus" -> result.success(ChronoReminder.status(this))
                    "reminderSet" -> {
                        val minutes = requireNotNull(call.argument<Int>("minutes"))
                        ChronoReminder.set(this, minutes)
                        if (minutes > 0 && permission == null && Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                            // Answered once the person has chosen. If Android no longer asks, it answers at once.
                            permission = result
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 411)
                        } else result.success(ChronoReminder.status(this))
                    }
                    "notificationSettings" -> {
                        startActivity(if (Build.VERSION.SDK_INT >= 26)
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                        result.success(null)
                    }
                    "takeLaunchTarget" -> {
                        // Reopening from Recents replays the old intent; that is not a new tap on the reminder.
                        val replay = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
                        val target = intent.getStringExtra(ChronoReminder.EXTRA_OPEN)
                        intent.removeExtra(ChronoReminder.EXTRA_OPEN)
                        result.success(if (replay) null else target)
                    }
                    "pickFolder" -> {
                        if (picker != null) result.error("busy", Words.text(this, R.string.widgetFolderPickerAlreadyOpen), null)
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
                    "pickImage" -> {
                        if (imagePicker != null) result.error("busy", Words.text(this, R.string.widgetPicturePickerAlreadyOpen), null)
                        else {
                            imagePicker = result
                            try {
                                startActivityForResult(if (Build.VERSION.SDK_INT >= 33)
                                    Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*")
                                else Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*"), 412)
                            } catch (e: Exception) { imagePicker = null; result.error("picker", e.message, null) }
                        }
                    }
                    "folderLabel", "listDirectory", "readFile", "readFiles", "writeFile", "removeEntry", "readBytes", "writeBytes" -> io.execute {
                        try {
                            val tree = Uri.parse(requireNotNull(call.argument<String>("uri")))
                            val root = files.root(tree)
                            val response: Any? = when (call.method) {
                                "folderLabel" -> {
                                    val id = DocumentsContract.getTreeDocumentId(tree)
                                    if (id.startsWith("primary:")) Words.text(this, R.string.widgetInternalStorage) + id.removePrefix("primary:") else id
                                }
                                "listDirectory" -> {
                                    val path = call.argument<String>("path") ?: ""
                                    val folder = files.resolveDirectory(tree, root, files.components(path), false)
                                    if (folder == null) emptyList<Map<String, Any>>() else files.childrenRestored(tree, folder).filter { !it.name.startsWith(".") }.map {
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
                                "readFiles" -> files.readFiles(tree, requireNotNull(call.argument<String>("path")),
                                    requireNotNull(call.argument<List<String>>("names")))
                                "readBytes" -> files.readBytes(tree.toString(), requireNotNull(call.argument<String>("path")))
                                "writeBytes" -> {
                                    files.createBytes(tree, requireNotNull(call.argument<String>("path")),
                                        requireNotNull(call.argument<ByteArray>("bytes")))
                                    null
                                }
                                "removeEntry" -> {
                                    val parts = files.components(requireNotNull(call.argument<String>("path")))
                                    require(parts.isNotEmpty())
                                    val folder = files.resolveDirectory(tree, root, parts.dropLast(1), false)
                                    val document = folder?.let { parent -> files.children(tree, parent).find { it.name == parts.last() } }
                                    if (document != null) {
                                        // Provider folder deletes are recursive, so only remove a folder that is
                                        // already empty, counting hidden entries too.
                                        check(!document.directory || files.children(tree, document.uri).isEmpty()) { Words.text(this, R.string.widgetFolderIsNotEmpty) }
                                        check(DocumentsContract.deleteDocument(contentResolver, document.uri)) { Words.text(this, R.string.widgetCouldNotRemove, "name" to parts.last()) }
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
                        catch (e: java.nio.charset.CharacterCodingException) { runOnUiThread { result.error("ENCODING", e.message, null) } }
                        catch (e: Exception) { runOnUiThread { result.error("storage", e.message ?: Words.text(this, R.string.widgetDataFolderUnavailable), null) } }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 411) return
        permission?.success(ChronoReminder.status(this))
        permission = null
    }

    @Deprecated("Uses FlutterActivity's activity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 412) { returnImage(if (resultCode == Activity.RESULT_OK) data?.data else null); return }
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

    private fun returnImage(uri: Uri?) {
        val result = imagePicker ?: return
        imagePicker = null
        if (uri == null) { result.success(null); return }
        io.execute {
            try {
                val bytes = Pictures.load(contentResolver, uri)
                runOnUiThread { result.success(bytes) }
            } catch (_: Exception) {
                runOnUiThread { result.error("picture", Words.text(this, R.string.widgetThatPictureCouldNotBeRead), null) }
            } catch (_: OutOfMemoryError) {
                runOnUiThread { result.error("picture", Words.text(this, R.string.widgetThatPictureIsTooLarge), null) }
            }
        }
    }

    override fun onDestroy() { io.shutdown(); super.onDestroy() }
}
