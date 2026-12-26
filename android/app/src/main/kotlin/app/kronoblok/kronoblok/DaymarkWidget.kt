package app.kronoblok.kronoblok

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONArray
import java.util.TimeZone

/** Which daymarks each widget shows. Every widget on the home screen has its own choice, in its own order. */
object DaymarkChoice {
    private fun key(id: Int) = "daymarks_$id"

    fun get(context: Context, id: Int): List<String> {
        val saved = ToolboxWidget.prefs(context).getString(key(id), null) ?: return emptyList()
        return try { JSONArray(saved).let { list -> List(list.length()) { list.getString(it) } } }
        catch (_: org.json.JSONException) { emptyList() }
    }

    fun set(context: Context, id: Int, ids: List<String>) =
        ToolboxWidget.prefs(context).edit().putString(key(id), JSONArray(ids).toString()).apply()

    fun remove(context: Context, ids: IntArray) {
        val editor = ToolboxWidget.prefs(context).edit()
        for (id in ids) editor.remove(key(id))
        editor.apply()
    }

    /** Follows the widgets to the numbers they get when a backup is restored. */
    fun move(context: Context, old: IntArray, new: IntArray) {
        val saved = old.map { get(context, it) }
        remove(context, old)
        new.forEachIndexed { i, id -> set(context, id, saved[i]) }
    }

    /** Opens the window where this widget's daymarks are chosen. */
    fun edit(context: Context, id: Int): PendingIntent = PendingIntent.getActivity(context, id,
        Intent(context, DaymarkPickActivity::class.java)
            .setAction("app.kronoblok.widget.CHOOSE")
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    /** Every entry in the file, or null when Daymark has not been opened yet or its file is gone. */
    fun entries(context: Context): List<DaymarkEntry>? = source(context)?.let(DaymarkFile::parse)

    /** The unit chosen in the app. */
    fun unit(context: Context): String = source(context)?.let(DaymarkFile::unit) ?: "days"

    private fun source(context: Context): String? {
        val prefs = ToolboxWidget.prefs(context)
        val folder = prefs.getString("folder", null) ?: return null
        val path = prefs.getString("daymark", null) ?: return null
        return DataTree(context.contentResolver).readFile(folder, path)
    }
}

/** One daymark on the home screen, with its own colour, emoji or picture. Tapping it opens that daymark. */
class DaymarkWidget : AppWidgetProvider() {
    companion object {
        private const val DARK = 0xFF1C1820.toInt()

        /** White or near-black, whichever reads better on [fill]. The app chooses the same way. */
        fun inkOn(fill: Int): Int {
            fun luminance(color: Int): Double {
                fun part(value: Int): Double {
                    val c = value / 255.0
                    return if (c <= 0.03928) c / 12.92 else Math.pow((c + 0.055) / 1.055, 2.4)
                }
                return 0.2126 * part(Color.red(color)) + 0.7152 * part(Color.green(color)) + 0.0722 * part(Color.blue(color))
            }
            val l = luminance(fill)
            return if (1.05 / (l + .05) >= (l + .05) / (luminance(DARK) + .05)) Color.WHITE else DARK
        }

        fun size(context: Context, id: Int): Pair<Int, Int> {
            val options = AppWidgetManager.getInstance(context).getAppWidgetOptions(id)
            // The narrow width goes with the tall height: that is the widget with the phone upright.
            val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            return (if (width > 0) width else 150) to (if (height > 0) height else 150)
        }

        fun draw(context: Context, id: Int) {
            AppWidgetManager.getInstance(context).updateAppWidget(id, views(context, id))
        }

        fun views(context: Context, id: Int): RemoteViews {
            val (width, height) = size(context, id)
            val row = height < 110
            val views = RemoteViews(context.packageName,
                if (row) R.layout.widget_day_row else R.layout.widget_day)
            val today = Widgets.today()
            var message = R.string.widgetChooseADaymark
            val entry = try {
                val chosen = DaymarkChoice.get(context, id)
                if (chosen.isNotEmpty()) message = R.string.widgetChooseAnotherDaymark
                DaymarkFile.chosen(DaymarkChoice.entries(context) ?: emptyList(), chosen, today).firstOrNull()
            } catch (_: Exception) {
                message = R.string.widgetCannotReadTheFileOpenCalico
                null
            }
            views.setViewVisibility(R.id.widget_day_body, if (entry == null) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.widget_day_empty, if (entry == null) View.VISIBLE else View.GONE)
            if (entry == null) {
                views.setImageViewResource(R.id.widget_day_fill, R.drawable.widget_fill)
                views.setInt(R.id.widget_day_fill, "setColorFilter", Widgets.SURFACE)
                views.setTextViewText(R.id.widget_day_empty, Words.text(context, message))
                views.setOnClickPendingIntent(R.id.widget_day,
                    if (message == R.string.widgetCannotReadTheFileOpenCalico) Widgets.open(context, id, "daymark") else DaymarkChoice.edit(context, id))
                return views
            }
            val photo = entry.image?.let { photo(context, it, width, height) }
            if (photo != null) {
                views.setImageViewBitmap(R.id.widget_day_fill, photo)
                views.setInt(R.id.widget_day_fill, "setColorFilter", Color.TRANSPARENT)
            } else {
                views.setImageViewResource(R.id.widget_day_fill, R.drawable.widget_fill)
                views.setInt(R.id.widget_day_fill, "setColorFilter", entry.color ?: Widgets.SURFACE)
            }
            val plain = photo == null && entry.color == null
            val ink = if (photo != null) Color.WHITE else entry.color?.let(::inkOn) ?: Widgets.INK
            val zone = TimeZone.getDefault()
            val count = entry.count(context, today, zone, DaymarkChoice.unit(context))
            val bar = entry.style == "bar" || entry.style == "blocks"
            views.setTextViewText(R.id.widget_day_emoji, entry.emoji)
            // On a small widget the title needs that room more.
            val emoji = entry.emoji.isNotEmpty() && (if (row) width >= 220 else height >= 150)
            views.setViewVisibility(R.id.widget_day_emoji, if (emoji) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.widget_day_bar, if (bar) View.VISIBLE else View.GONE)
            if (bar) {
                val fill = if (plain) Widgets.PRIMARY else ink
                views.setImageViewBitmap(R.id.widget_day_bar, bar(entry, today, zone, width - 32, fill))
            }
            // Room for the bar along the bottom.
            val lift = if (bar) 10 else 0
            val px = context.resources.displayMetrics
            fun dp(value: Int) = (value * px.density).toInt()
            if (row) {
                views.setViewPadding(R.id.widget_day_body, dp(16), 0, dp(16), dp(lift))
                views.setTextViewTextSize(R.id.widget_day_small, TypedValue.COMPLEX_UNIT_SP, if (width < 220) 10f else 12f)
                views.setTextViewTextSize(R.id.widget_day_big, TypedValue.COMPLEX_UNIT_SP,
                    if (!count.phrase) 24f else if (width < 220) 12f else 15f)
                if (count.phrase && width < 220) {
                    // Two short lines, so that the title keeps its half.
                    views.setInt(R.id.widget_day_big, "setMaxLines", 2)
                    views.setInt(R.id.widget_day_big, "setMaxWidth", dp(66))
                }
            } else {
                val edge = if (height < 140) 10 else 16
                val below = if (bar) maxOf(edge, 18) else edge
                views.setViewPadding(R.id.widget_day_body, dp(14), dp(edge), dp(14), dp(below))
                // Whole lines only: what is left above the count, in lines of the person's own text size.
                val room = dp(height - edge - below - 44 - 18 - (if (emoji) 26 else 0))
                val line = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, 18f, px)
                views.setInt(R.id.widget_day_title, "setMaxLines", (room / line).toInt().coerceIn(1, 4))
            }
            views.setTextViewText(R.id.widget_day_title, entry.title)
            views.setTextColor(R.id.widget_day_title, ink)
            views.setTextViewText(R.id.widget_day_big, count.big)
            views.setTextColor(R.id.widget_day_big, if (plain) Widgets.PRIMARY else ink)
            views.setTextViewText(R.id.widget_day_small, count.small)
            views.setTextColor(R.id.widget_day_small, if (plain) Widgets.MUTED else ink)
            views.setViewVisibility(R.id.widget_day_small, if (count.small.isEmpty()) View.GONE else View.VISIBLE)
            views.setContentDescription(R.id.widget_day, "${entry.title}, ${count.text}")
            views.setOnClickPendingIntent(R.id.widget_day, Widgets.open(context, id, "daymark/${entry.id}"))
            return views
        }

        /** The bar or the blocks, drawn [width] dp wide and 6 dp high. */
        fun bar(entry: DaymarkEntry, today: Int, zone: TimeZone, width: Int, fill: Int): Bitmap {
            val scale = 3f
            val w = maxOf(40, width) * scale
            val h = 6 * scale
            val bitmap = Bitmap.createBitmap(w.toInt(), h.toInt(), Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            val on = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = fill }
            val off = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = (fill and 0xFFFFFF) or 0x30000000 }
            if (entry.style == "bar") {
                canvas.drawRoundRect(RectF(0f, 0f, w, h), h / 2, h / 2, off)
                val end = w * entry.progress(today, zone)
                if (end > 0) canvas.drawRoundRect(RectF(0f, 0f, maxOf(end, h), h), h / 2, h / 2, on)
            } else {
                val (filled, total) = entry.blocks(today, zone)
                val gap = 2 * scale
                val each = (w - gap * (total - 1)) / total
                for (i in 0 until total) {
                    val x = i * (each + gap)
                    canvas.drawRoundRect(RectF(x, 0f, x + each, h), 2 * scale, 2 * scale, if (i < filled) on else off)
                }
            }
            return bitmap
        }

        /** The picture cut to the widget's shape and darkened for white text, or null when it cannot be shown. */
        private fun photo(context: Context, image: String, width: Int, height: Int): Bitmap? = try {
            val prefs = ToolboxWidget.prefs(context)
            val file = prefs.getString("daymark", null)!!
            val path = if ('/' in file) "${file.substringBeforeLast('/')}/$image" else image
            DataTree(context.contentResolver).readBytes(prefs.getString("folder", null)!!, path)
                ?.let { cut(it, width, height) }
        } catch (_: Exception) { null }

        fun cut(bytes: ByteArray, width: Int, height: Int): Bitmap? {
            // Two pixels a dp is sharp enough, and keeps within what Android lets a widget carry.
            val scale = minOf(2f, 700f / maxOf(width, height))
            val w = (width * scale).toInt()
            val h = (height * scale).toInt()
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
            var sample = 1
            while (bounds.outWidth / (sample * 2) >= w && bounds.outHeight / (sample * 2) >= h) sample *= 2
            val source = BitmapFactory.decodeByteArray(bytes, 0, bytes.size,
                BitmapFactory.Options().apply { inSampleSize = sample }) ?: return null
            val fit = maxOf(w / source.width.toFloat(), h / source.height.toFloat())
            val result = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(result)
            val area = RectF(0f, 0f, w.toFloat(), h.toFloat())
            val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
            paint.shader = BitmapShader(source, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply {
                setLocalMatrix(Matrix().apply {
                    setScale(fit, fit)
                    postTranslate((w - source.width * fit) / 2, (h - source.height * fit) / 2)
                })
            }
            canvas.drawRoundRect(area, 28 * scale, 28 * scale, paint)
            paint.shader = null
            paint.color = 0x94000000.toInt()
            canvas.drawRoundRect(area, 28 * scale, 28 * scale, paint)
            return result
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        Widgets.later(goAsync()) {
            Widgets.schedule(context)
            for (id in ids) draw(context, id)
        }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) =
        Widgets.later(goAsync()) { draw(context, id) }

    override fun onDeleted(context: Context, ids: IntArray) = DaymarkChoice.remove(context, ids)
    override fun onDisabled(context: Context) = Widgets.schedule(context)
    override fun onRestored(context: Context, old: IntArray, new: IntArray) = DaymarkChoice.move(context, old, new)
}

/** Several daymarks in the order they were chosen. Tapping one opens it. */
class DaymarkListWidget : AppWidgetProvider() {
    companion object {
        fun draw(context: Context, id: Int) {
            val manager = AppWidgetManager.getInstance(context)
            manager.updateAppWidget(id, views(context, id))
            @Suppress("DEPRECATION")
            manager.notifyAppWidgetViewDataChanged(id, R.id.widget_list)
        }

        fun views(context: Context, id: Int): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_day_list)
            views.setTextViewText(R.id.widget_empty,
                Words.text(context, if (DaymarkChoice.get(context, id).isEmpty()) R.string.widgetChooseDaymarks
                    else R.string.widgetChooseOtherDaymarks))
            views.setContentDescription(R.id.widget_choose, Words.text(context, R.string.widgetChooseDaymarks))
            views.setOnClickPendingIntent(R.id.widget_empty, DaymarkChoice.edit(context, id))
            views.setOnClickPendingIntent(R.id.widget_choose, DaymarkChoice.edit(context, id))
            views.setOnClickPendingIntent(R.id.widget_day_title, Widgets.open(context, id, "daymark"))
            val adapter = Intent(context, DaymarkListService::class.java)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            // A distinct data URI keeps one list adapter per widget.
            adapter.data = Uri.parse("daymark://widget/$id")
            @Suppress("DEPRECATION")
            views.setRemoteAdapter(R.id.widget_list, adapter)
            views.setEmptyView(R.id.widget_list, R.id.widget_empty)
            // Each row fills in its own daymark, so this one intent has to be changeable. It only ever opens this app.
            views.setPendingIntentTemplate(R.id.widget_list, PendingIntent.getActivity(context, id,
                Widgets.openIntent(context, "$id/list"), PendingIntent.FLAG_UPDATE_CURRENT or
                    (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)))
            return views
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        Widgets.later(goAsync()) {
            Widgets.schedule(context)
            for (id in ids) draw(context, id)
        }
    }

    override fun onDeleted(context: Context, ids: IntArray) = DaymarkChoice.remove(context, ids)
    override fun onDisabled(context: Context) = Widgets.schedule(context)
    override fun onRestored(context: Context, old: IntArray, new: IntArray) = DaymarkChoice.move(context, old, new)
}

class DaymarkListService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory = DaymarkListFactory(applicationContext,
        intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID))
}

class DaymarkListFactory(private val context: Context, private val id: Int) : RemoteViewsService.RemoteViewsFactory {
    private var rows: List<DaymarkEntry> = emptyList()
    private var broken = false
    private var unit = "days"

    override fun onCreate() {}
    override fun onDestroy() {}

    override fun onDataSetChanged() {
        broken = false
        rows = try {
            unit = DaymarkChoice.unit(context)
            DaymarkFile.chosen(DaymarkChoice.entries(context) ?: emptyList(), DaymarkChoice.get(context, id), Widgets.today())
        } catch (_: Exception) {
            broken = true
            emptyList()
        }
    }

    override fun getCount(): Int = if (broken) 1 else rows.size
    override fun getViewTypeCount(): Int = 2
    override fun getItemId(position: Int): Long = position.toLong()
    override fun hasStableIds(): Boolean = false
    override fun getLoadingView(): RemoteViews? = null

    override fun getViewAt(position: Int): RemoteViews {
        val entry = rows.getOrNull(position)
            ?: return RemoteViews(context.packageName, R.layout.widget_row_header).apply {
                setTextViewText(R.id.widget_row_text, if (broken) Words.text(context, R.string.widgetCannotReadTheFileOpenCalico) else "")
                setTextViewTextSize(R.id.widget_row_text, android.util.TypedValue.COMPLEX_UNIT_SP, 13f)
                setTextColor(R.id.widget_row_text, Widgets.MUTED)
            }
        // Worked out as it is drawn, so a list left on screen over midnight is right when it is next read.
        val count = entry.count(context, Widgets.today(), TimeZone.getDefault(), unit)
        val bar = entry.style == "bar" || entry.style == "blocks"
        return RemoteViews(context.packageName, R.layout.widget_row_day).apply {
            setTextViewText(R.id.widget_day_emoji, entry.emoji)
            setViewVisibility(R.id.widget_day_emoji, if (entry.emoji.isEmpty()) View.GONE else View.VISIBLE)
            setTextViewText(R.id.widget_row_text, entry.title)
            setTextViewText(R.id.widget_day_big, count.big)
            setTextViewTextSize(R.id.widget_day_big, TypedValue.COMPLEX_UNIT_SP, if (count.phrase) 15f else 20f)
            setTextViewText(R.id.widget_day_small, count.small)
            setViewVisibility(R.id.widget_day_small, if (count.small.isEmpty()) View.GONE else View.VISIBLE)
            setViewVisibility(R.id.widget_day_bar, if (bar) View.VISIBLE else View.GONE)
            if (bar) setImageViewBitmap(R.id.widget_day_bar, DaymarkWidget.bar(entry, Widgets.today(), TimeZone.getDefault(),
                280, Widgets.PRIMARY))
            setOnClickFillInIntent(R.id.widget_row, Intent().putExtra(ChronoReminder.EXTRA_OPEN, "daymark/${entry.id}"))
        }
    }
}
