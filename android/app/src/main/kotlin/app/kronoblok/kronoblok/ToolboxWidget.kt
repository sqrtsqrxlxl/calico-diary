package app.kronoblok.kronoblok

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONObject

/**
 * A 4×3 home-screen widget that shows either Plain Tasks (a checklist you can tick off) or MochaList (what you are
 * reading or watching), switched with the two tabs at its top. It reads the files in the data folder itself, so it
 * stays current even when the app is closed.
 */
class ToolboxWidget : AppWidgetProvider() {
    companion object {
        private const val PREFS = "toolbox_widget"
        private const val ACTION_SWITCH = "app.kronoblok.widget.SWITCH"
        private const val ACTION_ITEM = "app.kronoblok.widget.ITEM"
        const val EXTRA_MODE = "mode"
        const val EXTRA_LINE = "line"
        const val EXTRA_TEXT = "text"
        const val MODE_TASKS = "tasks"
        const val MODE_MEDIA = "media"

        fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        fun mode(context: Context, id: Int): String = prefs(context).getString("mode_$id", MODE_TASKS) ?: MODE_TASKS

        /** Called by the app whenever the data folder or an app's file changes. */
        fun configure(context: Context, folder: String?, tasks: String?, media: String?) {
            prefs(context).edit()
                .putString("folder", folder)
                .putString("tasks", tasks)
                .putString("media", media)
                .apply()
            refresh(context)
        }

        /** Redraws every widget from the files. */
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, ToolboxWidget::class.java))
            for (id in ids) draw(context, manager, id)
            @Suppress("DEPRECATION")
            manager.notifyAppWidgetViewDataChanged(ids, R.id.widget_list)
        }

        private fun draw(context: Context, manager: AppWidgetManager, id: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_toolbox)
            val mode = mode(context, id)
            fun tab(view: Int, value: String) {
                val on = value == mode
                views.setInt(view, "setBackgroundResource", if (on) R.drawable.widget_tab_on else R.drawable.widget_tab_off)
                views.setTextColor(view, if (on) 0xFFFFFFFF.toInt() else 0xFF7D7491.toInt())
                views.setOnClickPendingIntent(view, PendingIntent.getBroadcast(context, id * 4 + if (value == MODE_TASKS) 0 else 1,
                    Intent(context, ToolboxWidget::class.java).setAction(ACTION_SWITCH)
                        .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id).putExtra(EXTRA_MODE, value),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
            }
            tab(R.id.widget_tab_tasks, MODE_TASKS)
            tab(R.id.widget_tab_media, MODE_MEDIA)
            val open = PendingIntent.getActivity(context, 0,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            views.setOnClickPendingIntent(R.id.widget_open, open)
            views.setOnClickPendingIntent(R.id.widget_empty, open)

            val adapter = Intent(context, ToolboxWidgetService::class.java)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            // A distinct data URI keeps one list adapter per widget.
            adapter.data = Uri.parse("toolbox://widget/$id")
            @Suppress("DEPRECATION")
            views.setRemoteAdapter(R.id.widget_list, adapter)
            views.setEmptyView(R.id.widget_list, R.id.widget_empty)
            views.setPendingIntentTemplate(R.id.widget_list, PendingIntent.getBroadcast(context, id * 4 + 2,
                Intent(context, ToolboxWidget::class.java).setAction(ACTION_ITEM)
                    .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE))
            manager.updateAppWidget(id, views)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) draw(context, manager, id)
        @Suppress("DEPRECATION")
        manager.notifyAppWidgetViewDataChanged(ids, R.id.widget_list)
    }

    override fun onDeleted(context: Context, ids: IntArray) {
        val editor = prefs(context).edit()
        for (id in ids) editor.remove("mode_$id")
        editor.apply()
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        when (intent.action) {
            ACTION_SWITCH -> {
                if (id == AppWidgetManager.INVALID_APPWIDGET_ID) return
                prefs(context).edit().putString("mode_$id", intent.getStringExtra(EXTRA_MODE) ?: MODE_TASKS).apply()
                val manager = AppWidgetManager.getInstance(context)
                draw(context, manager, id)
                @Suppress("DEPRECATION")
                manager.notifyAppWidgetViewDataChanged(id, R.id.widget_list)
            }
            ACTION_ITEM -> {
                val line = intent.getIntExtra(EXTRA_LINE, -1)
                val text = intent.getStringExtra(EXTRA_TEXT) ?: return
                if (line < 0) return
                val pending = goAsync()
                Thread {
                    try { checkOff(context, line, text) } catch (_: Exception) {
                        // The file changed or is unavailable: the redraw shows what is really there.
                    } finally {
                        refresh(context)
                        pending.finish()
                    }
                }.start()
            }
        }
    }

    /** Ticks the task on [line], but only if that line still reads [text]. */
    private fun checkOff(context: Context, line: Int, text: String) {
        val prefs = prefs(context)
        val folder = prefs.getString("folder", null) ?: return
        val path = prefs.getString("tasks", null) ?: return
        val files = DataTree(context.contentResolver)
        val source = files.readFile(folder, path) ?: return
        val lines = TaskFile.split(source)
        if (line >= lines.size || lines[line].first != text) return
        val toggled = TaskFile.check(text) ?: return
        val next = StringBuilder()
        lines.forEachIndexed { i, (body, ending) -> next.append(if (i == line) toggled else body).append(ending) }
        files.writeFile(folder, path, source, next.toString())
    }
}

class ToolboxWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
        ToolboxWidgetFactory(applicationContext,
            intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID))
}

/** One row of the widget's list. */
sealed class WidgetRow {
    data class Header(val text: String, val big: Boolean) : WidgetRow()
    data class Task(val title: String, val note: String, val line: Int, val raw: String, val waiting: Boolean) : WidgetRow()
    data class Media(val title: String, val detail: String) : WidgetRow()
    data class Message(val text: String) : WidgetRow()
}

class ToolboxWidgetFactory(private val context: Context, private val id: Int) : RemoteViewsService.RemoteViewsFactory {
    private var rows: List<WidgetRow> = emptyList()

    override fun onCreate() {}
    override fun onDestroy() {}

    override fun onDataSetChanged() {
        rows = try { load() } catch (e: Exception) { listOf(WidgetRow.Message("Cannot read the file. Open Toolbox to check it.")) }
    }

    private fun load(): List<WidgetRow> {
        val prefs = ToolboxWidget.prefs(context)
        val folder = prefs.getString("folder", null) ?: return emptyList()
        val files = DataTree(context.contentResolver)
        return if (ToolboxWidget.mode(context, id) == ToolboxWidget.MODE_MEDIA) {
            val path = prefs.getString("media", null)
                ?: return listOf(WidgetRow.Message("Open MochaList in Toolbox once to show it here."))
            val source = files.readFile(folder, path) ?: return listOf(WidgetRow.Message("MochaList file not found."))
            MediaFile.rows(source)
        } else {
            val path = prefs.getString("tasks", null)
                ?: return listOf(WidgetRow.Message("Open Plain Tasks in Toolbox once to show it here."))
            val source = files.readFile(folder, path) ?: return listOf(WidgetRow.Message("Tasks file not found."))
            TaskFile.rows(source)
        }
    }

    override fun getCount(): Int = rows.size
    override fun getViewTypeCount(): Int = 4
    override fun getItemId(position: Int): Long = position.toLong()
    override fun hasStableIds(): Boolean = false
    override fun getLoadingView(): RemoteViews? = null

    override fun getViewAt(position: Int): RemoteViews {
        val row = rows.getOrNull(position) ?: return RemoteViews(context.packageName, R.layout.widget_row_header)
        return when (row) {
            is WidgetRow.Header -> RemoteViews(context.packageName, R.layout.widget_row_header).apply {
                setTextViewText(R.id.widget_row_text, row.text)
                setTextViewTextSize(R.id.widget_row_text, android.util.TypedValue.COMPLEX_UNIT_SP, if (row.big) 15f else 12f)
                setTextColor(R.id.widget_row_text, if (row.big) 0xFF3B2F5C.toInt() else 0xFF7D7491.toInt())
            }
            is WidgetRow.Message -> RemoteViews(context.packageName, R.layout.widget_row_header).apply {
                setTextViewText(R.id.widget_row_text, row.text)
                setTextViewTextSize(R.id.widget_row_text, android.util.TypedValue.COMPLEX_UNIT_SP, 13f)
                setTextColor(R.id.widget_row_text, 0xFF7D7491.toInt())
            }
            is WidgetRow.Media -> RemoteViews(context.packageName, R.layout.widget_row_media).apply {
                setTextViewText(R.id.widget_row_text, row.title)
                setTextViewText(R.id.widget_row_detail, row.detail)
                setViewVisibility(R.id.widget_row_detail, if (row.detail.isEmpty()) View.GONE else View.VISIBLE)
            }
            is WidgetRow.Task -> RemoteViews(context.packageName, R.layout.widget_row_task).apply {
                setTextViewText(R.id.widget_row_text, row.title)
                setTextColor(R.id.widget_row_text, if (row.waiting) 0xFFBDB3D4.toInt() else 0xFF2A2140.toInt())
                setTextViewText(R.id.widget_row_detail, row.note)
                setViewVisibility(R.id.widget_row_detail, if (row.note.isEmpty()) View.GONE else View.VISIBLE)
                setImageViewResource(R.id.widget_row_check, if (row.waiting) R.drawable.widget_waiting else R.drawable.widget_check)
                if (!row.waiting) {
                    setOnClickFillInIntent(R.id.widget_row_check, Intent()
                        .putExtra(ToolboxWidget.EXTRA_LINE, row.line)
                        .putExtra(ToolboxWidget.EXTRA_TEXT, row.raw))
                }
            }
        }
    }
}

/** The small part of the Plain Tasks text format the widget needs. The app's parser is the full one. */
object TaskFile {
    private val task = Regex("""^(\s*)(?:\{([^|}]+?)(?:\s*\|\s*"(.*?)")?\s*\}\s*)?(->\s*)?\[([ xX]?)\]\s*(.*)$""")
    private val heading = Regex("""^(={1,3})(.*?)\1$""")

    /** Lines with their own endings, so a rewrite keeps the file's line breaks. */
    fun split(source: String): List<Pair<String, String>> {
        val result = mutableListOf<Pair<String, String>>()
        var start = 0
        var i = 0
        while (i < source.length) {
            val c = source[i]
            if (c == '\r' || c == '\n') {
                val ending = if (c == '\r' && i + 1 < source.length && source[i + 1] == '\n') "\r\n" else c.toString()
                result.add(source.substring(start, i) to ending)
                i += ending.length
                start = i
            } else i++
        }
        if (start < source.length) result.add(source.substring(start) to "")
        return result
    }

    /** [line] with its box ticked, or null if it is not an open task. */
    fun check(line: String): String? {
        val match = task.find(line.removePrefix("﻿")) ?: return null
        if (match.groupValues[5].lowercase() == "x") return null
        val after = if (match.groups[2] != null) line.indexOf('}') + 1 else 0
        val open = line.indexOf('[', after)
        val close = line.indexOf(']', open)
        if (open < 0 || close < 0) return null
        return line.replaceRange(open, close + 1, "[x]")
    }

    private class Parsed(val line: Int, val raw: String, val title: String, val done: Boolean,
                         val address: String, val reference: String?, val referenceTitle: String?,
                         val deferred: Boolean, val list: String, val headings: List<String>) {
        var note = StringBuilder()
        var parent: Parsed? = null
    }

    fun rows(source: String): List<WidgetRow> {
        val lines = split(source)
        var list = "My list"
        var expectTitle = true
        val headings = mutableListOf<String>()
        val counters = intArrayOf(0, 0, 0)
        val tasks = mutableListOf<Parsed>()
        var previous: Parsed? = null
        var noteTarget: Parsed? = null
        for ((i, pair) in lines.withIndex()) {
            val raw = if (i == 0) pair.first.removePrefix("﻿") else pair.first
            val text = raw.trim()
            if (noteTarget != null && text.startsWith(">")) {
                val note = text.substring(1).removePrefix(" ")
                if (noteTarget.note.isNotEmpty()) noteTarget.note.append(' ')
                noteTarget.note.append(note)
                continue
            }
            noteTarget = null
            if (text.isEmpty() || text.startsWith("#") || text == "<Todo-List>" || text == "</Todo-List>") continue
            if (text == "---") {
                expectTitle = true; previous = null; headings.clear(); counters.fill(0); continue
            }
            val h = heading.find(text)
            if (h != null) {
                previous = null; expectTitle = false
                val depth = 4 - h.groupValues[1].length
                while (headings.size < depth) headings.add("Untitled")
                headings[depth - 1] = h.groupValues[2].trim()
                while (headings.size > depth) headings.removeAt(headings.size - 1)
                counters[depth - 1]++
                for (d in depth until 3) counters[d] = 0
                continue
            }
            val m = task.find(raw)
            if (m != null) {
                expectTitle = false
                val address = (listOf(list) + counters.take(headings.size).map { it.toString() }).joinToString("/")
                val parsed = Parsed(i, pair.first, m.groupValues[6].split(';').first().trim(),
                    m.groupValues[5].lowercase() == "x", address, m.groups[2]?.value?.trim(), m.groups[3]?.value,
                    m.groups[4] != null, list, headings.toList())
                if (parsed.deferred && parsed.reference == null) parsed.parent = previous
                tasks.add(parsed)
                previous = parsed
                noteTarget = parsed
                continue
            }
            if (expectTitle) { list = text; expectTitle = false }
        }
        for (t in tasks.filter { it.deferred && it.reference != null }) {
            val matches = tasks.filter { it.address == t.reference && (t.referenceTitle == null || it.title == t.referenceTitle) }
            if (matches.size == 1) t.parent = matches.single()
        }
        val open = tasks.filter { !it.done }
        if (open.isEmpty()) return listOf(WidgetRow.Message(if (tasks.isEmpty()) "No tasks yet." else "All done. ✓"))
        val result = mutableListOf<WidgetRow>()
        var lastList: String? = null
        var lastHeading: String? = null
        val lists = tasks.map { it.list }.distinct()
        for (t in open) {
            if (t.list != lastList) {
                if (lists.size > 1) result.add(WidgetRow.Header(t.list, true))
                lastList = t.list; lastHeading = null
            }
            val section = t.headings.joinToString(" · ")
            if (section.isNotEmpty() && section != lastHeading) result.add(WidgetRow.Header(section, false))
            lastHeading = section
            val waiting = t.deferred && (t.parent == null || !t.parent!!.done)
            result.add(WidgetRow.Task(t.title, t.note.toString(), t.line, t.raw, waiting))
        }
        return result
    }
}

/** What MochaList shows on the widget: what you are on now, then the wish list. */
object MediaFile {
    fun rows(source: String): List<WidgetRow> {
        val json = JSONObject(source.removePrefix("﻿"))
        val tags = mutableMapOf<String, String>()
        json.optJSONArray("tags")?.let { array ->
            for (i in 0 until array.length()) array.optJSONObject(i)?.let { tags[it.optString("id")] = it.optString("name") }
        }
        val entries = json.optJSONArray("entries") ?: return listOf(WidgetRow.Message("Your list is empty."))
        val all = (0 until entries.length()).mapNotNull { entries.optJSONObject(it) }
            .sortedByDescending { it.optString("updatedAt") }
        val result = mutableListOf<WidgetRow>()
        for ((status, label) in listOf("in_progress" to "In progress", "planned" to "Wish list")) {
            val group = all.filter { it.optString("status") == status }
            if (group.isEmpty()) continue
            result.add(WidgetRow.Header("$label  ${group.size}", true))
            for (entry in group) {
                val tag = tags[entry.optString("tagId")] ?: ""
                val rating = if (entry.isNull("rating")) null else entry.optDouble("rating")
                val detail = listOfNotNull(tag.ifEmpty { null },
                    rating?.let { "★ " + if (it % 1.0 == 0.0) it.toInt().toString() else it.toString() }).joinToString("  ·  ")
                result.add(WidgetRow.Media(entry.optString("title"), detail))
            }
        }
        return if (result.isEmpty()) listOf(WidgetRow.Message("Nothing in progress or on the wish list.")) else result
    }
}
