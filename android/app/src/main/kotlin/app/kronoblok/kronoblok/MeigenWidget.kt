package app.kronoblok.kronoblok

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.view.View
import android.widget.RemoteViews

/** A saved line picked at random, with the date it was written. Tapping it opens that line. */
class MeigenWidget : AppWidgetProvider() {
    companion object {
        private fun key(id: Int) = "meigen_$id"

        /** Redraws one widget; [next] picks another line, otherwise the one on show stays while it exists. */
        fun draw(context: Context, id: Int, next: Boolean) {
            AppWidgetManager.getInstance(context).updateAppWidget(id, views(context, id, next))
        }

        fun views(context: Context, id: Int, next: Boolean): RemoteViews {
            val prefs = ToolboxWidget.prefs(context)
            val views = RemoteViews(context.packageName, R.layout.widget_meigen)
            var message = "No lines yet"
            val line = try {
                val folder = prefs.getString("folder", null)
                // Kept under the names of its own settings, apart from each widget's line.
                val path = prefs.getString("meigen", null)
                val source = if (folder == null || path == null) null else DataTree(context.contentResolver).readFile(folder, path)
                MeigenFile.pick(source?.let(MeigenFile::parse) ?: emptyList(), prefs.getString(key(id), null), next)
            } catch (_: Exception) {
                message = CANNOT_READ
                null
            }
            views.setViewVisibility(R.id.widget_meigen_body, if (line == null) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.widget_meigen_empty, if (line == null) View.VISIBLE else View.GONE)
            // Cleared as well as hidden, so that a deleted line is nowhere on the home screen.
            views.setTextViewText(R.id.widget_meigen_text, line?.text ?: "")
            views.setTextViewText(R.id.widget_meigen_date, line?.let { Civil.label(it.day) } ?: "")
            views.setTextViewText(R.id.widget_meigen_empty, message)
            views.setOnClickPendingIntent(R.id.widget_meigen,
                Widgets.open(context, id, if (line == null) "meigen" else "meigen/${line.id}"))
            if (line != null) prefs.edit().putString(key(id), line.id).apply()
            return views
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        Widgets.later(goAsync()) { for (id in ids) draw(context, id, next = true) }

    override fun onDeleted(context: Context, ids: IntArray) {
        val editor = ToolboxWidget.prefs(context).edit()
        for (id in ids) editor.remove(key(id))
        editor.apply()
    }
}
