package app.kronoblok.kronoblok

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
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
            var message = R.string.widgetNoQuotesYetTheFirstLine
            val line = try {
                val folder = prefs.getString("folder", null)
                // Kept under the names of its own settings, apart from each widget's line.
                val path = prefs.getString("meigen", null)
                val source = if (folder == null || path == null) null else DataTree(context.contentResolver).readFile(folder, path)
                MeigenFile.pick(source?.let(MeigenFile::parse) ?: emptyList(), prefs.getString(key(id), null), next)
            } catch (_: Exception) {
                message = R.string.widgetCannotReadTheFileOpenCalico
                null
            }
            views.setViewVisibility(R.id.widget_meigen_body, if (line == null) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.widget_meigen_empty, if (line == null) View.VISIBLE else View.GONE)
            val ink = line?.color?.let(DaymarkWidget::inkOn)
            val fill = line?.color ?: Widgets.SURFACE
            if (line?.pattern in patterns) {
                val (width, height) = DaymarkWidget.size(context, id)
                views.setImageViewBitmap(R.id.widget_meigen_fill,
                    background(width, height, fill, line!!.pattern!!, ink ?: Widgets.PRIMARY))
                views.setInt(R.id.widget_meigen_fill, "setColorFilter", Color.TRANSPARENT)
            } else {
                views.setImageViewResource(R.id.widget_meigen_fill, R.drawable.widget_fill)
                views.setInt(R.id.widget_meigen_fill, "setColorFilter", fill)
            }
            views.setTextColor(R.id.widget_meigen_text, ink ?: Widgets.INK)
            views.setTextColor(R.id.widget_meigen_date, ink ?: Widgets.MUTED)
            views.setTextViewText(R.id.widget_meigen_emoji, line?.emoji ?: "")
            views.setViewVisibility(R.id.widget_meigen_emoji, if (line?.emoji.isNullOrEmpty()) View.GONE else View.VISIBLE)
            // Cleared as well as hidden, so that a deleted line is nowhere on the home screen.
            views.setTextViewText(R.id.widget_meigen_text, line?.text ?: "")
            views.setTextViewText(R.id.widget_meigen_date, line?.let { Words.date(context, it.day) } ?: "")
            views.setTextViewText(R.id.widget_meigen_empty, Words.text(context, message))
            views.setOnClickPendingIntent(R.id.widget_meigen,
                Widgets.open(context, id, if (line == null) "meigen" else "meigen/${line.id}"))
            if (line != null) prefs.edit().putString(key(id), line.id).apply()
            return views
        }

        private val patterns = setOf("dots", "stripes", "grid", "waves", "confetti")

        /** The same patterns as in the app's card_style.dart. */
        fun background(width: Int, height: Int, fill: Int, pattern: String, ink: Int): Bitmap {
            val scale = minOf(2f, 700f / maxOf(width, height))
            val bitmap = Bitmap.createBitmap((width * scale).toInt(), (height * scale).toInt(), Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap).apply { scale(scale, scale) }
            val w = width.toFloat()
            val h = height.toFloat()
            val shape = Path().apply { addRoundRect(RectF(0f, 0f, w, h), 28f, 28f, Path.Direction.CW) }
            canvas.drawPath(shape, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = fill })
            canvas.clipPath(shape)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = (ink and 0xFFFFFF) or 0x0F000000 }
            fun line(size: Float) = Paint(paint).apply { style = Paint.Style.STROKE; strokeWidth = size }
            fun steps(from: Float, to: Float, step: Float) = generateSequence(from) { it + step }.takeWhile { it < to }
            when (pattern) {
                "dots" -> steps(7f, h + 7, 14f).forEachIndexed { row, y ->
                    for (x in steps(if (row % 2 == 0) 7f else 14f, w + 7, 14f)) canvas.drawCircle(x, y, 2f, paint)
                }
                "stripes" -> for (x in steps(-h, w + 18, 18f)) canvas.drawLine(x, h + 3, x + h + 6, -3f, line(6f))
                "grid" -> {
                    for (x in steps(10f, w, 20f)) canvas.drawLine(x, 0f, x, h, line(1.2f))
                    for (y in steps(10f, h, 20f)) canvas.drawLine(0f, y, w, y, line(1.2f))
                }
                "waves" -> for (y in steps(8f, h + 8, 16f)) canvas.drawPath(Path().apply {
                    moveTo(0f, y)
                    for (x in steps(0f, w, 24f)) {
                        quadTo(x + 6, y - 7, x + 12, y)
                        quadTo(x + 18, y + 7, x + 24, y)
                    }
                }, line(2f))
                "confetti" -> for (row in 0..(height / 22)) for (col in 0..(width / 22)) {
                    val n = (row * 7 + col * 13 + row * col * 3) % 16
                    canvas.save()
                    canvas.translate(col * 22 + 5 + n % 4 * 3.5f, row * 22 + 5 + n / 4 * 3.5f)
                    canvas.rotate(n * 22.5f)
                    canvas.drawRect(-4f, -1.5f, 4f, 1.5f, paint)
                    canvas.restore()
                }
            }
            return bitmap
        }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: android.os.Bundle) =
        Widgets.later(goAsync()) { draw(context, id, next = false) }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        Widgets.later(goAsync()) { for (id in ids) draw(context, id, next = true) }

    override fun onDeleted(context: Context, ids: IntArray) {
        val editor = ToolboxWidget.prefs(context).edit()
        for (id in ids) editor.remove(key(id))
        editor.apply()
    }
}
