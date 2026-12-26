package app.kronoblok.kronoblok

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.AbsoluteSizeSpan
import android.text.style.ForegroundColorSpan
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONObject

/**
 * A 4×3 home-screen widget that shows either Plain Tasks (a checklist you can tick off) or MochaList (what you are
 * reading or watching), switched with the two tabs at its top. In Plain Tasks it shows one list or folder at a time,
 * My Day unless you pick another, and its + button adds a task there. It reads the files in the data folder itself,
 * so it stays current even when the app is closed.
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

        /** The list or folder this widget shows, or null until the file has been read once. */
        fun folder(context: Context, id: Int): TaskFolder? =
            prefs(context).getString("folder_$id", null)?.let(TaskFolder::decode)

        fun setFolder(context: Context, id: Int, folder: TaskFolder) {
            prefs(context).edit().putString("folder_$id", folder.encode()).apply()
        }

        /** Redraws one widget after its list or folder changed. */
        fun refresh(context: Context, id: Int) {
            val manager = AppWidgetManager.getInstance(context)
            draw(context, manager, id)
            @Suppress("DEPRECATION")
            manager.notifyAppWidgetViewDataChanged(id, R.id.widget_list)
        }

        /** Just the folder name at the top, once the list behind it has been read. */
        fun showFolderName(context: Context, id: Int, folder: TaskFolder) {
            val views = RemoteViews(context.packageName, R.layout.widget_toolbox)
            views.setTextViewText(R.id.widget_folder_text, folder.label)
            AppWidgetManager.getInstance(context).partiallyUpdateAppWidget(id, views)
        }

        /** Called by the app whenever the data folder or an app's file changes. */
        fun configure(context: Context, folder: String?, tasks: String?, media: String?, daymark: String?, meigen: String?) {
            prefs(context).edit()
                .putString("folder", folder)
                .putString("tasks", tasks)
                .putString("media", media)
                .putString("daymark", daymark)
                .putString("meigen", meigen)
                .apply()
            Widgets.refresh(context)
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
                views.setOnClickPendingIntent(view, PendingIntent.getBroadcast(context, id * 8 + if (value == MODE_TASKS) 0 else 1,
                    Intent(context, ToolboxWidget::class.java).setAction(ACTION_SWITCH)
                        .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id).putExtra(EXTRA_MODE, value),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
            }
            tab(R.id.widget_tab_tasks, MODE_TASKS)
            tab(R.id.widget_tab_media, MODE_MEDIA)
            views.setContentDescription(R.id.widget_add, Words.text(context, R.string.widgetAddATask))
            views.setContentDescription(R.id.widget_open, Words.text(context, R.string.widgetOpenCalico))
            views.setContentDescription(R.id.widget_folder_chevron, Words.text(context, R.string.widgetChooseFolder))
            views.setTextViewText(R.id.widget_empty, Words.text(context, R.string.widgetSetup))
            val open = PendingIntent.getActivity(context, 0,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            views.setOnClickPendingIntent(R.id.widget_open, open)
            views.setOnClickPendingIntent(R.id.widget_empty, open)

            // Plain Tasks only: the folder name opens a picker, + adds a task there.
            val tasks = mode == MODE_TASKS
            views.setViewVisibility(R.id.widget_folder, if (tasks) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.widget_add, if (tasks) View.VISIBLE else View.GONE)
            views.setTextViewText(R.id.widget_folder_text, folder(context, id)?.label ?: Words.text(context, R.string.tasksMyDay))
            fun action(kind: String, code: Int) = PendingIntent.getActivity(context, id * 8 + code,
                Intent(context, WidgetActionActivity::class.java)
                    .setAction(kind)
                    .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            views.setOnClickPendingIntent(R.id.widget_folder, action(WidgetActionActivity.PICK_FOLDER, 3))
            views.setOnClickPendingIntent(R.id.widget_add, action(WidgetActionActivity.ADD_TASK, 4))

            val adapter = Intent(context, ToolboxWidgetService::class.java)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            // A distinct data URI keeps one list adapter per widget.
            adapter.data = Uri.parse("toolbox://widget/$id")
            @Suppress("DEPRECATION")
            views.setRemoteAdapter(R.id.widget_list, adapter)
            views.setEmptyView(R.id.widget_list, R.id.widget_empty)
            views.setPendingIntentTemplate(R.id.widget_list, PendingIntent.getBroadcast(context, id * 8 + 2,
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
        for (id in ids) editor.remove("mode_$id").remove("folder_$id")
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
        WeekendOutbox.note(context, folder, path, source, next.toString(), sameOrder = true)
    }
}

class ToolboxWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
        ToolboxWidgetFactory(applicationContext,
            intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID))
}

/** One row of the widget's list. */
sealed class WidgetRow {
    /** level 0: a MochaList group, 1: a list, 2: a section. */
    data class Header(val text: String, val level: Int, val count: Int? = null) : WidgetRow()
    data class Task(val title: String, val note: String, val line: Int, val raw: String, val waiting: Boolean) : WidgetRow()
    data class Media(val title: String, val kind: String, val rating: Double?) : WidgetRow()
    /** [text] is a string resource, which may say {name}. */
    data class Message(val text: Int, val name: String = "") : WidgetRow()
}

class ToolboxWidgetFactory(private val context: Context, private val id: Int) : RemoteViewsService.RemoteViewsFactory {
    private var rows: List<WidgetRow> = emptyList()

    override fun onCreate() {}
    override fun onDestroy() {}

    override fun onDataSetChanged() {
        rows = try { load() } catch (e: Exception) { listOf(WidgetRow.Message(R.string.widgetCannotReadTheFileOpenCalico)) }
    }

    private fun load(): List<WidgetRow> {
        val prefs = ToolboxWidget.prefs(context)
        val folder = prefs.getString("folder", null) ?: return emptyList()
        val files = DataTree(context.contentResolver)
        return if (ToolboxWidget.mode(context, id) == ToolboxWidget.MODE_MEDIA) {
            val path = prefs.getString("media", null)
                ?: return listOf(WidgetRow.Message(R.string.widgetOpenMochaListInCalicoOnceTo))
            val source = files.readFile(folder, path) ?: return listOf(WidgetRow.Message(R.string.widgetMochaListFileNotFound))
            MediaFile.rows(source, context)
        } else {
            val path = prefs.getString("tasks", null)
                ?: return listOf(WidgetRow.Message(R.string.widgetOpenPlainTasksInCalicoOnce))
            val source = files.readFile(folder, path) ?: return listOf(WidgetRow.Message(R.string.widgetTasksFileNotFound))
            val folder = ToolboxWidget.folder(context, id)?.takeIf { TaskFile.folders(source).contains(it) }
                ?: TaskFile.defaultFolder(source)
            if (folder != null && folder != ToolboxWidget.folder(context, id)) {
                ToolboxWidget.setFolder(context, id, folder)
                ToolboxWidget.showFolderName(context, id, folder)
            }
            TaskFile.rows(source, folder)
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
                val text = SpannableStringBuilder(row.text)
                if (row.count != null) {
                    val start = text.length
                    text.append("   ${row.count}")
                    text.setSpan(ForegroundColorSpan(0xFFA59CB8.toInt()), start, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                    text.setSpan(AbsoluteSizeSpan(13, true), start, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                }
                setTextViewText(R.id.widget_row_text, text)
                setTextViewTextSize(R.id.widget_row_text, android.util.TypedValue.COMPLEX_UNIT_SP,
                    when (row.level) { 0 -> 19f; 1 -> 15f; else -> 12f })
                setTextColor(R.id.widget_row_text, if (row.level < 2) 0xFF3B2F5C.toInt() else 0xFF7D7491.toInt())
            }
            is WidgetRow.Message -> RemoteViews(context.packageName, R.layout.widget_row_header).apply {
                setTextViewText(R.id.widget_row_text, Words.text(context, row.text, "name" to row.name))
                setTextViewTextSize(R.id.widget_row_text, android.util.TypedValue.COMPLEX_UNIT_SP, 13f)
                setTextColor(R.id.widget_row_text, 0xFF7D7491.toInt())
            }
            is WidgetRow.Media -> RemoteViews(context.packageName, R.layout.widget_row_media).apply {
                setTextViewText(R.id.widget_row_text, row.title)
                setTextViewText(R.id.widget_row_detail, row.kind)
                setViewVisibility(R.id.widget_row_detail, if (row.kind.isEmpty()) View.GONE else View.VISIBLE)
                if (row.rating == null) {
                    setViewVisibility(R.id.widget_row_stars, View.GONE)
                } else {
                    setViewVisibility(R.id.widget_row_stars, View.VISIBLE)
                    setTextViewText(R.id.widget_row_stars, stars(row.rating))
                    setContentDescription(R.id.widget_row_stars, Words.text(context, R.string.widgetOutOf5Stars,
                        "rating" to "${row.rating}".removeSuffix(".0")))
                }
            }
            is WidgetRow.Task -> RemoteViews(context.packageName, R.layout.widget_row_task).apply {
                setTextViewText(R.id.widget_row_text, row.title)
                setTextColor(R.id.widget_row_text, if (row.waiting) 0xFFBDB3D4.toInt() else 0xFF2A2140.toInt())
                setTextViewText(R.id.widget_row_detail, row.note)
                setViewVisibility(R.id.widget_row_detail, if (row.note.isEmpty()) View.GONE else View.VISIBLE)
                setImageViewResource(R.id.widget_row_check, if (row.waiting) R.drawable.widget_waiting else R.drawable.widget_check)
                if (!row.waiting) {
                    setContentDescription(R.id.widget_row_check, Words.text(context, R.string.tasksMarkDone))
                    setOnClickFillInIntent(R.id.widget_row_check, Intent()
                        .putExtra(ToolboxWidget.EXTRA_LINE, row.line)
                        .putExtra(ToolboxWidget.EXTRA_TEXT, row.raw))
                }
            }
        }
    }
}

/** Five stars, filled up to [rating]; a half star is a paler gold. */
fun stars(rating: Double): CharSequence {
    val text = SpannableStringBuilder()
    for (i in 1..5) {
        val start = text.length
        text.append('★')
        val color = when {
            rating >= i -> 0xFFC49A5A
            rating >= i - 0.5 -> 0x80C49A5A
            else -> 0xFFE6E0F2
        }
        text.setSpan(ForegroundColorSpan(color.toInt()), start, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
    }
    return text
}

/** A list, or a section inside one, that the widget can show and add to. */
data class TaskFolder(val list: String, val headings: List<String>) {
    val label: String get() = if (headings.isEmpty()) list else headings.joinToString(" · ")
    fun contains(other: TaskFolder) =
        other.list == list && other.headings.size >= headings.size && other.headings.take(headings.size) == headings
    fun encode(): String = (listOf(list) + headings).joinToString("\u001f")
    companion object {
        fun decode(text: String): TaskFolder? {
            val parts = text.split('\u001f')
            return if (parts.isEmpty() || parts[0].isEmpty()) null else TaskFolder(parts[0], parts.drop(1))
        }
    }
}

/** The small part of the Plain Tasks text format the widget needs. The app's parser is the full one. */
object TaskFile {
    private val task = Regex("""^(\s*)(?:\{([^|}]+?)(?:\s*\|\s*"(.*?)")?\s*\}\s*)?(->\s*)?\[([ xX]?)\]\s*(.*)$""", RegexOption.DOT_MATCHES_ALL)
    private val heading = Regex("""^(={1,3})(.*?)\1$""", RegexOption.DOT_MATCHES_ALL)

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
                         val deferred: Boolean, val folder: TaskFolder) {
        var note = StringBuilder()
        var parent: Parsed? = null
    }

    /** What the file holds, read the same way the app reads it. */
    private class Document(val lines: List<Pair<String, String>>, val tasks: List<Parsed>,
                           val folders: List<TaskFolder>, val starts: Map<TaskFolder, Int>, val ends: Set<Int>)

    private fun isMyDay(list: String) = list.trim().lowercase() == "my day"

    private fun parse(source: String): Document {
        val lines = split(source)
        var list = "My list"
        var expectTitle = true
        val headings = mutableListOf<String>()
        val counters = intArrayOf(0, 0, 0)
        val tasks = mutableListOf<Parsed>()
        val folders = mutableListOf<TaskFolder>()
        // Where tasks of each folder start, and the lines that end any folder.
        val starts = mutableMapOf<TaskFolder, Int>()
        val ends = mutableSetOf<Int>()
        fun open(folder: TaskFolder, start: Int) {
            if (folder !in starts) { folders.add(folder); starts[folder] = start }
        }
        var previous: Parsed? = null
        var noteTarget: Parsed? = null
        for ((i, pair) in lines.withIndex()) {
            val raw = if (i == 0) pair.first.removePrefix("\uFEFF") else pair.first
            val text = raw.trim()
            if (noteTarget != null && text.startsWith(">")) {
                val note = text.substring(1).removePrefix(" ")
                if (noteTarget.note.isNotEmpty()) noteTarget.note.append(' ')
                noteTarget.note.append(note)
                continue
            }
            noteTarget = null
            if (text == "</Todo-List>") { ends.add(i); continue }
            if (text.isEmpty() || text.startsWith("#") || text == "<Todo-List>") continue
            if (text == "---") {
                ends.add(i)
                expectTitle = true; previous = null; headings.clear(); counters.fill(0); continue
            }
            val h = heading.find(text)
            if (h != null) {
                ends.add(i)
                if (expectTitle) open(TaskFolder(list, emptyList()), i)
                previous = null; expectTitle = false
                val depth = 4 - h.groupValues[1].length
                while (headings.size < depth) headings.add("Untitled")
                headings[depth - 1] = h.groupValues[2].trim()
                while (headings.size > depth) headings.removeAt(headings.size - 1)
                counters[depth - 1]++
                for (d in depth until 3) counters[d] = 0
                open(TaskFolder(list, headings.toList()), i + 1)
                continue
            }
            val m = task.find(raw)
            if (m != null) {
                if (expectTitle) open(TaskFolder(list, emptyList()), i)
                expectTitle = false
                val address = (listOf(list) + counters.take(headings.size).map { it.toString() }).joinToString("/")
                val parsed = Parsed(i, pair.first, m.groupValues[6].split(';').first().trim(),
                    m.groupValues[5].lowercase() == "x", address, m.groups[2]?.value?.trim(), m.groups[3]?.value,
                    m.groups[4] != null, TaskFolder(list, headings.toList()))
                if (parsed.deferred && parsed.reference == null) parsed.parent = previous
                tasks.add(parsed)
                previous = parsed
                noteTarget = parsed
                continue
            }
            if (expectTitle) { list = text; expectTitle = false; open(TaskFolder(list, emptyList()), i + 1) }
        }
        for (t in tasks.filter { it.deferred && it.reference != null }) {
            val matches = tasks.filter { it.address == t.reference && (t.referenceTitle == null || it.title == t.referenceTitle) }
            if (matches.size == 1) t.parent = matches.single()
        }
        // Lists hold their sections, so a list is listed once with its sections under it; My Day comes first.
        val ordered = folders.filter { isMyDay(it.list) } + folders.filter { !isMyDay(it.list) }
        return Document(lines, tasks, ordered, starts, ends)
    }

    /** Every list and section, in the order the app shows them. */
    fun folders(source: String): List<TaskFolder> = parse(source).folders

    /** My Day if there is one, otherwise the first list. */
    fun defaultFolder(source: String): TaskFolder? =
        parse(source).folders.firstOrNull { it.headings.isEmpty() }

    /** The open tasks of [folder] (all lists when null), with headings for its sections. */
    fun rows(source: String, folder: TaskFolder?): List<WidgetRow> {
        val doc = parse(source)
        val tasks = doc.tasks.filter { folder == null || folder.contains(it.folder) }
        val open = tasks.filter { !it.done }
        val name = folder?.label
        if (open.isEmpty()) {
            return listOf(when {
                tasks.isEmpty() && name != null -> WidgetRow.Message(R.string.widgetNothingInYetTapToAdd, name)
                tasks.isEmpty() -> WidgetRow.Message(R.string.widgetNoTasksYet)
                else -> WidgetRow.Message(R.string.widgetAllDone)
            })
        }
        val order = doc.folders.map { it.list }.distinct()
        val sorted = open.sortedBy { order.indexOf(it.folder.list) }
        val result = mutableListOf<WidgetRow>()
        var lastList: String? = null
        var lastHeading: String? = null
        val depth = folder?.headings?.size ?: 0
        for (t in sorted) {
            if (t.folder.list != lastList) {
                if (folder == null && order.size > 1) result.add(WidgetRow.Header(t.folder.list, 1))
                lastList = t.folder.list; lastHeading = null
            }
            val section = t.folder.headings.drop(depth).joinToString(" · ")
            if (section.isNotEmpty() && section != lastHeading) result.add(WidgetRow.Header(section, 2))
            lastHeading = section
            val waiting = t.deferred && (t.parent == null || !t.parent!!.done)
            result.add(WidgetRow.Task(t.title, t.note.toString(), t.line, t.raw, waiting))
        }
        return result
    }

    /**
     * [source] with a new open task [title] at the end of [folder]'s own tasks: after its last task, before any
     * blank lines and the next heading, so it lands in that folder and not in a section under it.
     */
    fun add(source: String, folder: TaskFolder, title: String): String {
        val clean = title.replace(Regex("[\\r\\n]+"), " ").replace(';', ',').trim()
        require(clean.isNotEmpty())
        val doc = parse(source)
        val lines = doc.lines
        val newline = lines.firstOrNull { it.second.isNotEmpty() }?.second ?: "\n"
        val start = doc.starts[folder]
        val task = "[] $clean"
        if (start == null) {
            // A file with no lists yet: the task opens it.
            val joiner = if (source.isEmpty() || source.endsWith("\n") || source.endsWith("\r")) "" else newline
            return source + joiner + task + newline
        }
        var end = start
        while (end < lines.size && end !in doc.ends) end++
        var at = end
        while (at > start && lines[at - 1].first.isBlank()) at--
        val out = StringBuilder()
        for (i in 0..lines.size) {
            if (i == at) {
                if (out.isNotEmpty() && !out.endsWith("\n") && !out.endsWith("\r")) out.append(newline)
                out.append(task).append(newline)
            }
            if (i < lines.size) out.append(lines[i].first).append(lines[i].second)
        }
        return out.toString()
    }
}

/** What MochaList shows on the widget: what you are on now, then the wish list. */
object MediaFile {
    fun rows(source: String, context: Context): List<WidgetRow> {
        val json = JSONObject(source.removePrefix("﻿"))
        val tags = mutableMapOf<String, String>()
        json.optJSONArray("tags")?.let { array ->
            for (i in 0 until array.length()) array.optJSONObject(i)?.let { tags[it.optString("id")] = it.optString("name") }
        }
        val entries = json.optJSONArray("entries") ?: return listOf(WidgetRow.Message(R.string.widgetYourListIsEmpty))
        val all = (0 until entries.length()).mapNotNull { entries.optJSONObject(it) }
            .sortedByDescending { it.optString("updatedAt") }
        val result = mutableListOf<WidgetRow>()
        for ((status, label) in listOf("in_progress" to R.string.mediaInProgress,
            "planned" to R.string.mediaWishList)) {
            val group = all.filter { it.optString("status") == status }
            if (group.isEmpty()) continue
            result.add(WidgetRow.Header(Words.text(context, label), 0, group.size))
            for (entry in group) {
                val tag = tags[entry.optString("tagId")] ?: ""
                val rating = if (entry.isNull("rating")) null else entry.optDouble("rating").takeIf { it > 0 }
                result.add(WidgetRow.Media(entry.optString("title"), tag, rating))
            }
        }
        return if (result.isEmpty()) listOf(WidgetRow.Message(R.string.widgetNothingInProgressOrOnThe)) else result
    }
}
