package app.kronoblok.kronoblok

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID

/**
 * Leaves a note of each change a widget makes to the tasks file, for the app to put in the Weekend Update's log when it
 * next runs. The app reads the notes in lib/weekend/outbox.dart. Nothing is noted until the newspaper has been opened.
 */
object WeekendOutbox {
    private const val ENABLED = "weekend"

    fun enable(context: Context, on: Boolean) =
        ToolboxWidget.prefs(context).edit().putBoolean(ENABLED, on).apply()

    /** [sameOrder] when every task is where it was in the file. Never fails: the change itself is already saved. */
    fun note(context: Context, folder: String, path: String, before: String, after: String, sameOrder: Boolean,
             now: Long = System.currentTimeMillis()) {
        if (before == after || !ToolboxWidget.prefs(context).getBoolean(ENABLED, false)) return
        try {
            val box = File(context.filesDir, "weekend").apply { mkdirs() }
            // Named so that notes sort by time with the app's own, which count in microseconds.
            val name = "%017d-%s".format(Locale.ROOT, now * 1000, UUID.randomUUID().toString().take(8))
            val stamp = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'000Z'", Locale.ROOT)
                .apply { timeZone = TimeZone.getTimeZone("UTC") }.format(Date(now))
            val note = JSONObject()
                .put("folder", folder).put("app", "PlainTasks").put("path", path).put("atUtc", stamp)
                .put("before", before).put("after", after)
                .put("hint", JSONObject().put("sameOrder", sameOrder).put("edited", JSONObject.NULL)
                    .put("removed", JSONArray()))
                .put("undo", false)
            val temporary = File(box, "$name.json.tmp")
            temporary.writeText(note.toString())
            temporary.renameTo(File(box, "$name.json"))
        } catch (_: Exception) {
            // The app notices the change in the file, only not when it was made.
        }
    }
}
