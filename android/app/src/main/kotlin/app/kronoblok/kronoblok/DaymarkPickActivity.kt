package app.kronoblok.kronoblok

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.graphics.Typeface
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import java.util.TimeZone

/**
 * Chooses what a Daymark widget shows. Android opens it when the widget is added, and again from the widget. For the
 * single widget one tap chooses; for the list, the numbers show the order in which they were tapped.
 */
class DaymarkPickActivity : Activity() {
    private var widgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private var several = false
    private val chosen = mutableListOf<String>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        widgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        // Backing out while adding a widget leaves none behind.
        setResult(RESULT_CANCELED, result())
        // Any app may start this window, so it only ever touches a widget that is one of these two.
        val provider = AppWidgetManager.getInstance(this).getAppWidgetInfo(widgetId)?.provider
        if (provider?.packageName != packageName ||
            provider.className !in listOf(DaymarkWidget::class.java.name, DaymarkListWidget::class.java.name)) {
            finish()
            return
        }
        several = provider.className == DaymarkListWidget::class.java.name
        val today = Widgets.today()
        val zone = TimeZone.getDefault()
        val entries = try { DaymarkChoice.entries(this)?.let { DaymarkFile.active(it, today, zone) } ?: emptyList() }
            catch (_: Exception) { null }
        if (entries.isNullOrEmpty()) {
            showNone(Words.text(this, if (entries == null) R.string.widgetCannotReadTheFileOpenCalico
                else R.string.widgetNoDaymarksYet))
            return
        }
        val before = savedInstanceState?.getStringArrayList("chosen") ?: DaymarkChoice.get(this, widgetId)
        chosen.addAll(before.filter { id -> entries.any { it.id == id } })
        showEntries(entries.map { it to it.count(this, today, zone, DaymarkChoice.unit(this)).text })
    }

    override fun onSaveInstanceState(state: Bundle) {
        super.onSaveInstanceState(state)
        state.putStringArrayList("chosen", ArrayList(chosen))
    }

    private fun result() = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)

    private fun save() {
        val id = widgetId
        val app = applicationContext
        DaymarkChoice.set(app, id, chosen)
        val list = several
        Widgets.later(null) {
            Widgets.schedule(app)
            if (list) DaymarkListWidget.draw(app, id) else DaymarkWidget.draw(app, id)
        }
        setResult(RESULT_OK, result())
        finish()
    }

    private fun dp(value: Int) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value.toFloat(),
        resources.displayMetrics).toInt()

    private fun card(title: String) = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        setBackgroundResource(R.drawable.widget_dialog_background)
        setPadding(dp(24), dp(22), dp(24), dp(16))
        addView(label(title, 22f, Widgets.PRIMARY, bold = true))
        setContentView(this)
    }

    private fun label(value: String, size: Float, color: Int, bold: Boolean = false) = TextView(this).apply {
        text = value
        setTextColor(color)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
        if (bold) typeface = Typeface.DEFAULT_BOLD
    }

    private fun button(value: String, filled: Boolean, onClick: () -> Unit) =
        label(value, 15f, if (filled) 0xFFFFFFFF.toInt() else Widgets.PRIMARY, bold = true).apply {
            gravity = Gravity.CENTER
            minHeight = dp(44)
            setPadding(dp(20), 0, dp(20), 0)
            if (filled) setBackgroundResource(R.drawable.widget_tab_on)
            isFocusable = true
            setOnClickListener { onClick() }
        }

    private fun actions(card: LinearLayout, vararg buttons: TextView) {
        val row = LinearLayout(this).apply { gravity = Gravity.END }
        for (button in buttons) {
            row.addView(button, LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { marginStart = dp(8) })
        }
        card.addView(row, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(12) })
    }

    private fun showNone(message: String) = actions(card(message),
        button(Words.text(this, R.string.commonCancel), false) { finish() },
        button(Words.text(this, R.string.widgetOpenDaymark), true) {
            startActivity(Widgets.openIntent(this, "choose").putExtra(ChronoReminder.EXTRA_OPEN, "daymark"))
            finish()
        })

    private fun showEntries(entries: List<Pair<DaymarkEntry, String>>) {
        val card = card(Words.text(this, if (several) R.string.widgetChooseDaymarks else R.string.widgetChooseADaymark))
        val options = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val redraw = mutableListOf<() -> Unit>()
        val done = button(if (several) Words.text(this, R.string.commonSave) else "", true) { if (chosen.isNotEmpty()) save() }
        for ((entry, count) in entries) {
            val number = label("", 13f, 0xFFFFFFFF.toInt(), bold = true).apply { gravity = Gravity.CENTER }
            val row = LinearLayout(this).apply {
                gravity = Gravity.CENTER_VERTICAL
                minimumHeight = dp(58)
                setPadding(dp(14), dp(8), dp(12), dp(8))
                setBackgroundResource(R.drawable.widget_option)
                addView(LinearLayout(context).apply {
                    orientation = LinearLayout.VERTICAL
                    addView(label(listOf(entry.emoji, entry.title).filter { it.isNotEmpty() }.joinToString(" "), 16f,
                        Widgets.INK, bold = true))
                    addView(label(count, 13f, Widgets.MUTED))
                }, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f))
                addView(number, LinearLayout.LayoutParams(dp(28), dp(28)).apply { marginStart = dp(10) })
                isFocusable = true
                setOnClickListener {
                    if (!several) {
                        chosen.clear()
                        chosen.add(entry.id)
                        save()
                    } else {
                        if (!chosen.remove(entry.id)) chosen.add(entry.id)
                        redraw.forEach { it() }
                    }
                }
            }
            redraw.add {
                val at = chosen.indexOf(entry.id)
                row.isSelected = at >= 0
                number.text = if (several && at >= 0) "${at + 1}" else ""
                number.setBackgroundResource(when {
                    several && at >= 0 -> R.drawable.widget_number
                    several -> R.drawable.widget_check
                    at >= 0 -> R.drawable.widget_check_on
                    else -> 0
                })
                row.contentDescription = listOfNotNull(entry.title, count, if (several && at >= 0)
                    Words.text(this, R.string.widgetSelectedPosition, "n" to at + 1) else null).joinToString(", ")
                done.alpha = if (chosen.isEmpty()) .4f else 1f
                done.isEnabled = chosen.isNotEmpty()
            }
            options.addView(row, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(2) })
        }
        redraw.forEach { it() }
        // As tall as its rows, until that would push the buttons off the screen.
        val most = (resources.displayMetrics.heightPixels * .55).toInt()
        val scroll = object : ScrollView(this) {
            override fun onMeasure(width: Int, height: Int) =
                super.onMeasure(width, MeasureSpec.makeMeasureSpec(most, MeasureSpec.AT_MOST))
        }
        scroll.addView(options)
        card.addView(scroll, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(12) })
        val cancel = button(Words.text(this, R.string.commonCancel), false) { finish() }
        if (several) actions(card, cancel, done) else actions(card, cancel)
    }
}
